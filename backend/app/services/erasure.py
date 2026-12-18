"""Central account erasure. Soft-disable paths must not call this."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Optional
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.logging import log_security_event
from app.models import (
    AuditLog,
    GmailAccount,
    OtpVerification,
    PasswordReset,
    SecurityScan,
    User,
    UserSession,
)
from app.services.anonymize import anonymize_login_activities, anonymize_user_row
from app.services.audit_privacy import sanitize_audit_metadata
from app.services.gmail.revoke_outbox import enqueue_from_account


def now() -> datetime:
    return datetime.now(timezone.utc)


def erase_account(
    db: Session,
    *,
    target_user_id: UUID,
    actor_user_id: Optional[UUID],
    source: str,
) -> dict:
    """Erase one account inside a single transaction. Idempotent after first success.

    Returns a category summary suitable for logs/audit (no PII/secrets).
    """
    user = db.scalar(select(User).where(User.id == target_user_id).with_for_update())
    if user is None:
        raise AppError("UNKNOWN", "Account was not found", 404)

    if user.erasure_started_at is not None and user.anonymized_at is not None:
        return {"result": "already_erased", "source": source}

    moment = now()
    user.is_active = False
    user.deleted_at = user.deleted_at or moment
    user.erasure_started_at = user.erasure_started_at or moment
    user.updated_at = moment

    sessions_revoked = 0
    for session in db.scalars(
        select(UserSession).where(UserSession.user_id == user.id, UserSession.revoked_at.is_(None)).with_for_update()
    ):
        session.revoked_at = moment
        sessions_revoked += 1

    resets_completed = 0
    for reset in db.scalars(
        select(PasswordReset).where(PasswordReset.user_id == user.id, PasswordReset.completed_at.is_(None)).with_for_update()
    ):
        reset.completed_at = moment
        resets_completed += 1

    otp_cleared = 0
    for otp in db.scalars(select(OtpVerification).where(OtpVerification.user_id == user.id).with_for_update()):
        otp.pending_payload = None
        if otp.status == "active" and otp.consumed_at is None:
            otp.status = "expired"
            otp.consumed_at = moment
        otp_cleared += 1

    scans_deleted = 0
    for scan in db.scalars(select(SecurityScan).where(SecurityScan.user_id == user.id)):
        db.delete(scan)
        scans_deleted += 1

    account = db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id).with_for_update())
    outbox_created = False
    if account is not None:
        outbox = enqueue_from_account(db, account)
        outbox_created = outbox is not None
    else:
        # Still clear any orphaned scans/states if account row already gone
        from app.services.gmail.revoke_outbox import _delete_gmail_local

        _delete_gmail_local(db, user.id)

    login_scrubbed = anonymize_login_activities(db, user.id)
    anonymize_user_row(user)

    summary = {
        "result": "erased",
        "source": source,
        "sessions_revoked": sessions_revoked,
        "resets_completed": resets_completed,
        "otp_rows_cleared": otp_cleared,
        "scans_deleted": scans_deleted,
        "outbox_created": outbox_created,
        "login_scrubbed": login_scrubbed,
    }
    db.add(
        AuditLog(
            actor_user_id=actor_user_id,
            action="account.erase",
            target_type="user",
            target_id=str(user.id),
            metadata_json=sanitize_audit_metadata(
                {
                    "source": source,
                    "result": "erased",
                    "counts": {
                        "sessions_revoked": sessions_revoked,
                        "resets_completed": resets_completed,
                        "otp_rows_cleared": otp_cleared,
                        "scans_deleted": scans_deleted,
                        "outbox_created": 1 if outbox_created else 0,
                        "login_scrubbed": login_scrubbed,
                    },
                }
            ),
        )
    )
    log_security_event(
        "ADMIN_ACTION",
        "admin_action action=account.erase",
        action="account.erase",
        target_type="user",
        target_id=str(user.id),
        actor_present=actor_user_id is not None,
        source=source,
    )
    db.commit()
    return summary
