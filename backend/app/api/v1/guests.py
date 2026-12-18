from typing import Optional

from fastapi import APIRouter, Depends, Request
from pydantic import BaseModel, Field
from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.api.deps import Current, get_current, require
from app.core.database import get_db
from app.core.errors import AppError
from app.models import AuditLog, PrivacyAcceptance, PrivacyPolicy
from app.services.accounts import now
from app.services.guests import GuestService
from app.services.policy import active_version, has_consent

router = APIRouter()


class GuestStart(BaseModel):
    token: str
    privacy_accepted: bool
    expires_in: int


class GuestState(BaseModel):
    privacy_accepted: bool
    expires_in: int


class ConsentBody(BaseModel):
    accepted: bool


class PolicyBody(BaseModel):
    version: str = Field(min_length=1, max_length=40)
    requires_new_consent: bool = True


class PolicyPublic(BaseModel):
    version: str
    is_active: bool
    requires_new_consent: bool
    consent_count: int


def guests(db: Session = Depends(get_db)) -> GuestService:
    return GuestService(db)


def _state(guest, db: Session, token: Optional[str] = None) -> dict:
    remaining = max(0, int((guest.expires_at - now()).total_seconds()))
    body = {"privacy_accepted": has_consent(db, guest_id=guest.id), "expires_in": remaining}
    if token is not None:
        body["token"] = token
    return body


def _guest_token(request: Request) -> str:
    raw = request.headers.get("x-guest-token") or ""
    if not raw:
        scheme, _, value = request.headers.get("authorization", "").partition(" ")
        if scheme.lower() == "guest":
            raw = value.strip()
    if not raw:
        raise AppError("UNAUTHORIZED", "Session is not valid", 401)
    return raw.strip()


@router.post("/guest/sessions", response_model=GuestStart)
def start_guest(service: GuestService = Depends(guests)) -> dict:
    guest, token = service.start()
    return _state(guest, service.db, token)


@router.get("/guest/sessions/me", response_model=GuestState)
def guest_me(request: Request, service: GuestService = Depends(guests)) -> dict:
    guest = service.resolve(_guest_token(request))
    return _state(guest, service.db)


@router.post("/guest/sessions/privacy", response_model=GuestState)
def accept_guest(body: ConsentBody, request: Request, service: GuestService = Depends(guests)) -> dict:
    guest = service.resolve(_guest_token(request))
    service.accept(guest, body.accepted)
    return _state(guest, service.db)


@router.post("/guest/sessions/decline", response_model=GuestState)
def decline_guest(request: Request, service: GuestService = Depends(guests)) -> dict:
    guest = service.resolve(_guest_token(request))
    service.decline(guest)
    return {"privacy_accepted": False, "expires_in": 0}


@router.post("/guest/sessions/end", response_model=GuestState)
def end_guest(request: Request, service: GuestService = Depends(guests)) -> dict:
    guest = service.resolve(_guest_token(request))
    service.end(guest)
    return {"privacy_accepted": False, "expires_in": 0}


@router.post("/guest/transfer")
def transfer_guest(request: Request, current: Current = Depends(get_current), service: GuestService = Depends(guests)) -> dict:
    guest = service.resolve(_guest_token(request))
    moved = service.transfer(guest, current.user.id)
    return {"transferred": moved}


@router.get("/admin/policies", response_model=list[PolicyPublic])
def list_policies(current: Current = Depends(require("users.read")), db: Session = Depends(get_db)) -> list[PolicyPublic]:
    del current
    rows = db.scalars(select(PrivacyPolicy).order_by(PrivacyPolicy.effective_at.desc())).all()
    version = active_version(db)
    result = []
    for row in rows:
        count = int(
            db.scalar(
                select(func.count()).select_from(PrivacyAcceptance).where(PrivacyAcceptance.policy_version == row.version, PrivacyAcceptance.accepted.is_(True))
            )
            or 0
        )
        result.append(PolicyPublic(version=row.version, is_active=row.version == version and row.is_active, requires_new_consent=row.requires_new_consent, consent_count=count))
    return result


@router.post("/admin/policies", response_model=PolicyPublic)
def publish_policy(body: PolicyBody, current: Current = Depends(require("users.update")), db: Session = Depends(get_db)) -> PolicyPublic:
    version = body.version.strip()
    if db.scalar(select(PrivacyPolicy).where(PrivacyPolicy.version == version)):
        raise AppError("VALIDATION", "That policy version already exists", 409)
    for row in db.scalars(select(PrivacyPolicy).where(PrivacyPolicy.is_active.is_(True))):
        row.is_active = False
    db.add(PrivacyPolicy(version=version, language="en", content="", effective_at=now(), is_active=True, requires_new_consent=body.requires_new_consent))
    from app.services.audit_privacy import sanitize_audit_metadata

    db.add(
        AuditLog(
            actor_user_id=current.user.id,
            action="policy.publish",
            target_type="policy",
            target_id=version,
            metadata_json=sanitize_audit_metadata({}),
        )
    )
    db.commit()
    return PolicyPublic(version=version, is_active=True, requires_new_consent=body.requires_new_consent, consent_count=0)
