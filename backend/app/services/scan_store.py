from __future__ import annotations

from datetime import timedelta
from uuid import UUID

from sqlalchemy import func, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.logging import log_security_event
from app.models import AuditLog, SecurityScan, User
from app.schemas.common import ScanPublic
from app.services.accounts import now
from app.services.audit_privacy import sanitize_audit_metadata
from app.services.scanning import assess


class ScanService:
    def __init__(self, db: Session) -> None:
        self.db = db

    def create(self, *, user_id: UUID | None, guest_id: UUID | None, kind: str, content: str, share_with_providers: bool, expires_at=None) -> ScanPublic:
        since = now() - timedelta(minutes=1)
        owner = SecurityScan.user_id == user_id if user_id is not None else SecurityScan.guest_session_id == guest_id
        recent = int(self.db.scalar(select(func.count()).select_from(SecurityScan).where(owner, SecurityScan.created_at >= since)) or 0)
        if recent >= 20:
            raise AppError("TOO_MANY_ATTEMPTS", "Too many scans. Wait a minute and try again.", 429)
        assessment = assess(kind, content, share_links=share_with_providers)
        preview = " ".join(content.split())
        if len(preview) > 160:
            preview = f"{preview[:160]}…"
        row = SecurityScan(
            user_id=user_id,
            guest_session_id=guest_id,
            expires_at=expires_at,
            kind=kind,
            preview=preview,
            level=assessment.level,
            verdict=assessment.verdict,
            risk_score=assessment.risk_score,
            confidence=assessment.confidence,
            findings=assessment.findings,
            providers=assessment.provider_rows(),
            summary=assessment.summary,
        )
        self.db.add(row)
        self.db.commit()
        self.db.refresh(row)
        return _public(row)

    def list_for(self, *, user_id: UUID | None = None, guest_id: UUID | None = None) -> list[ScanPublic]:
        owner = SecurityScan.user_id == user_id if user_id is not None else SecurityScan.guest_session_id == guest_id
        rows = self.db.scalars(select(SecurityScan).where(owner).order_by(SecurityScan.created_at.desc()).limit(40))
        return [_public(row) for row in rows]

    def list_recent(self, limit: int = 200) -> list[ScanPublic]:
        """Admin overview. Returns stored previews only, never a full email body."""
        rows = self.db.execute(
            select(SecurityScan, User.full_name, User.email)
            .join(User, User.id == SecurityScan.user_id, isouter=True)
            .order_by(SecurityScan.created_at.desc())
            .limit(limit)
        )
        return [_public(scan, user_name=name, user_email=email) for scan, name, email in rows]

    def get_for(self, scan_id: UUID, *, user_id: UUID | None = None, guest_id: UUID | None = None) -> ScanPublic:
        row = self.db.get(SecurityScan, scan_id)
        if row is None or not _owns(row, user_id, guest_id):
            raise AppError("UNKNOWN", "Report was not found", 404)
        return _public(row)

    def delete_for(self, scan_id: UUID, *, user_id: UUID | None = None, guest_id: UUID | None = None) -> None:
        row = self.db.get(SecurityScan, scan_id)
        if row is None or not _owns(row, user_id, guest_id):
            raise AppError("UNKNOWN", "Report was not found", 404)
        self.db.delete(row)
        self.db.commit()

    def delete_link(self, scan_id: UUID, *, actor_id: UUID) -> None:
        """Admin removal of one stored link check. Email scans stay in place."""
        row = self.db.get(SecurityScan, scan_id)
        if row is None or row.kind != "link":
            raise AppError("UNKNOWN", "Report was not found", 404)
        self.db.add(
            AuditLog(
                actor_user_id=actor_id,
                action="scan.delete",
                target_type="scan",
                target_id=str(row.id)[:64],
                metadata_json=sanitize_audit_metadata({"source": "admin", "result": "ok"}),
            )
        )
        log_security_event(
            "ADMIN_ACTION",
            "admin_action action=scan.delete",
            action="scan.delete",
            target_type="scan",
            target_id=str(row.id)[:64],
        )
        self.db.delete(row)
        self.db.commit()


def _owns(row: SecurityScan, user_id: UUID | None, guest_id: UUID | None) -> bool:
    if user_id is not None:
        return row.user_id == user_id
    return guest_id is not None and row.guest_session_id == guest_id


def _public(row: SecurityScan, *, user_name: str | None = None, user_email: str | None = None) -> ScanPublic:
    return ScanPublic(
        id=row.id,
        kind=row.kind,
        preview=row.preview,
        level=row.level,
        verdict=row.verdict,
        risk_score=row.risk_score,
        confidence=row.confidence or "None",
        findings=list(row.findings or []),
        providers=list(row.providers or []),
        summary=row.summary,
        created_at=row.created_at,
        user_id=row.user_id,
        user_name=user_name,
        user_email=user_email,
    )
