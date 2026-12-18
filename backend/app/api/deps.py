from datetime import timedelta
from typing import Optional
from uuid import UUID

from fastapi import Depends, Request
from fastapi.security import HTTPAuthorizationCredentials, HTTPBearer
from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.database import get_db
from app.core.errors import AppError
from app.core.security import decode_token
from app.models import GuestSession, Role, User, UserRole, UserSession
from app.services.accounts import has_permission, now
from app.services.guests import GuestService
from app.services.policy import has_consent

bearer = HTTPBearer(auto_error=False)


class Current:
    def __init__(self, user: User, session_id: UUID) -> None:
        self.user = user
        self.session_id = session_id


class Principal:
    def __init__(self, user: Optional[User] = None, guest: Optional[GuestSession] = None) -> None:
        self.user = user
        self.guest = guest


def _reject_idle_session(session: UserSession, db: Session) -> None:
    idle = int(settings.session_idle_minutes or 0)
    if idle <= 0 or session.last_used_at is None:
        return
    if session.last_used_at + timedelta(minutes=idle) < now():
        session.revoked_at = now()
        db.commit()
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)


def _user_from_access(token: str, db: Session) -> Current:
    payload = decode_token(token)
    if payload.get("type") != "access":
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)
    session = db.get(UserSession, UUID(payload["sid"]))
    if session is None or session.revoked_at is not None or session.expires_at < now():
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)
    _reject_idle_session(session, db)
    user = db.get(User, UUID(payload["sub"]))
    if (
        user is None
        or user.deleted_at is not None
        or user.erasure_started_at is not None
        or user.anonymized_at is not None
        or user.is_banned
        or not user.is_active
    ):
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)
    session.last_used_at = now()
    db.commit()
    return Current(user=user, session_id=session.id)


def get_current(
    credentials: Optional[HTTPAuthorizationCredentials] = Depends(bearer),
    db: Session = Depends(get_db),
) -> Current:
    if credentials is None or credentials.scheme.lower() != "bearer":
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)
    return _user_from_access(credentials.credentials, db)


# Alias required by the Phase 9 master prompt naming.
get_current_user = get_current


def require(permission: str):
    def _inner(current: Current = Depends(get_current)) -> Current:
        if not has_permission(current.user, permission):
            raise AppError("FORBIDDEN", "You do not have access to this action", 403)
        return current

    return _inner


def require_admin(current: Current = Depends(get_current), db: Session = Depends(get_db)) -> Current:
    linked = db.scalar(
        select(Role.id)
        .join(UserRole, UserRole.role_id == Role.id)
        .where(UserRole.user_id == current.user.id, Role.name == "admin")
        .limit(1)
    )
    if linked is None:
        raise AppError("FORBIDDEN", "You do not have access to this action", 403)
    return current


def _authorization(request: Request) -> tuple[str, str]:
    raw = request.headers.get("authorization", "")
    if " " not in raw:
        return "", ""
    scheme, value = raw.split(" ", 1)
    return scheme.lower(), value.strip()


def get_principal(request: Request, db: Session = Depends(get_db)) -> Principal:
    scheme, token = _authorization(request)
    if scheme == "bearer" and token:
        current = _user_from_access(token, db)
        return Principal(user=current.user)
    if scheme == "guest" and token:
        guest = GuestService(db).resolve(token)
        return Principal(guest=guest)
    raise AppError("UNAUTHORIZED", "Session is not valid", 401)


def require_consented(principal: Principal = Depends(get_principal), db: Session = Depends(get_db)) -> Principal:
    if principal.user is not None and has_consent(db, user_id=principal.user.id):
        return principal
    if principal.guest is not None and principal.guest.status == "active" and has_consent(db, guest_id=principal.guest.id):
        return principal
    raise AppError("CONSENT_REQUIRED", "Privacy consent is required", 403)


def client_ip(request: Request) -> str:
    if request.client is None:
        return ""
    return request.client.host or ""


def device_from(request: Request, fallback: str) -> str:
    return (request.headers.get("x-device-name") or fallback or "Unknown device")[:160]
