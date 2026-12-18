from datetime import timedelta
from uuid import UUID

from sqlalchemy import delete, select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.errors import AppError
from app.core.security import hash_token, new_token
from app.models import AuditLog, GuestSession, PrivacyAcceptance, SecurityScan
from app.services.accounts import now
from app.services.policy import active_version, has_consent


class GuestService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def expire_due(self) -> None:
        due = list(self.db.scalars(select(GuestSession).where(GuestSession.invalidated_at.is_(None), GuestSession.expires_at <= now())))
        for guest in due:
            self._wipe(guest, "expired")

    def start(self) -> tuple[GuestSession, str]:
        self.expire_due()
        raw = new_token()
        guest = GuestSession(
            token_hash=hash_token(raw),
            status="pending",
            expires_at=now() + timedelta(hours=settings.guest_session_hours),
            last_activity_at=now(),
        )
        self.db.add(guest)
        self.db.commit()
        self.db.refresh(guest)
        return guest, raw

    def resolve(self, raw: str) -> GuestSession:
        guest = self.db.scalar(select(GuestSession).where(GuestSession.token_hash == hash_token(raw)))
        if guest is None:
            raise AppError("UNAUTHORIZED", "Session is not valid", 401)
        if guest.invalidated_at is not None or guest.status in {"declined", "revoked", "expired"}:
            raise AppError("GUEST_EXPIRED", "This guest session has ended", 401)
        if guest.expires_at <= now():
            self._wipe(guest, "expired")
            raise AppError("GUEST_EXPIRED", "This guest session has ended", 401)
        guest.last_activity_at = now()
        self.db.commit()
        return guest

    def accept(self, guest: GuestSession, accepted: bool) -> bool:
        if not accepted:
            raise AppError("CONSENT_REQUIRED", "Privacy consent is required", 403)
        self._ensure_live(guest)
        version = active_version(self.db)
        if not has_consent(self.db, guest_id=guest.id):
            self.db.add(
                PrivacyAcceptance(
                    guest_session_id=guest.id,
                    policy_version=version,
                    accepted=True,
                    accepted_at=now(),
                    consent_source="guest",
                )
            )
        guest.status = "active"
        from app.services.audit_privacy import sanitize_audit_metadata

        self.db.add(
            AuditLog(
                actor_user_id=None,
                action="privacy.accept",
                target_type="guest",
                target_id=str(guest.id),
                metadata_json=sanitize_audit_metadata({"version": version}),
            )
        )
        self.db.commit()
        return True

    def decline(self, guest: GuestSession) -> None:
        self._wipe(guest, "declined")

    def end(self, guest: GuestSession) -> None:
        self._wipe(guest, "revoked")

    def transfer(self, guest: GuestSession, user_id: UUID) -> int:
        self._ensure_live(guest)
        if not has_consent(self.db, guest_id=guest.id):
            raise AppError("CONSENT_REQUIRED", "Privacy consent is required", 403)
        rows = list(self.db.scalars(select(SecurityScan).where(SecurityScan.guest_session_id == guest.id)))
        for row in rows:
            row.user_id = user_id
            row.guest_session_id = None
            row.expires_at = None
        guest.status = "revoked"
        guest.invalidated_at = now()
        from app.services.audit_privacy import sanitize_audit_metadata

        self.db.add(
            AuditLog(
                actor_user_id=user_id,
                action="guest.transfer",
                target_type="guest",
                target_id=str(guest.id),
                metadata_json=sanitize_audit_metadata({"scans": len(rows)}),
            )
        )
        self.db.commit()
        return len(rows)

    def _ensure_live(self, guest: GuestSession) -> None:
        if guest.invalidated_at is not None or guest.expires_at <= now():
            raise AppError("GUEST_EXPIRED", "This guest session has ended", 401)

    def _wipe(self, guest: GuestSession, status: str) -> None:
        self.db.execute(delete(SecurityScan).where(SecurityScan.guest_session_id == guest.id))
        guest.status = status
        guest.invalidated_at = now()
        self.db.add(AuditLog(actor_user_id=None, action=f"guest.{status}", target_type="guest", target_id=str(guest.id), metadata_json={}))
        self.db.commit()
