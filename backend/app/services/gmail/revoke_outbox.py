"""Encrypted Gmail revoke outbox: durable retry without restoring local Gmail access."""

from __future__ import annotations

import logging
import secrets
from datetime import datetime, timedelta, timezone
from typing import Optional
from uuid import UUID, uuid4

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.config import settings
from app.core.errors import AppError
from app.models import GmailAccount, GmailOauthState, GmailRevokeOutbox, GmailScan
from app.services.gmail.crypto import decrypt_text, encrypt_text, revoke_aad
from app.services.gmail.oauth import revoke_token

logger = logging.getLogger("cybersense.gmail.revoke_outbox")


def now() -> datetime:
    return datetime.now(timezone.utc)


def _ttl() -> timedelta:
    hours = max(24, min(72, int(settings.gmail_revoke_outbox_ttl_hours or 48)))
    return timedelta(hours=hours)


def _max_attempts() -> int:
    return max(1, int(settings.gmail_revoke_max_attempts or 5))


def _timeout() -> float:
    return float(settings.gmail_revoke_timeout_seconds or 8)


def backoff_seconds(attempts: int) -> int:
    # 30s, 60s, 120s, 240s, ... capped at 1 hour
    return min(3600, 30 * (2 ** max(0, attempts - 1)))


def enqueue_from_account(db: Session, account: GmailAccount) -> Optional[GmailRevokeOutbox]:
    """Move a usable token into the outbox and clear local Gmail rows. Caller owns the txn."""
    raw = ""
    if account.refresh_token_encrypted:
        try:
            raw = decrypt_text(account.refresh_token_encrypted)
        except AppError:
            raw = ""
    if not raw and account.access_token_encrypted:
        try:
            raw = decrypt_text(account.access_token_encrypted)
        except AppError:
            raw = ""
    if not raw:
        _delete_gmail_local(db, account.user_id)
        return None

    outbox_id = uuid4()
    aad = revoke_aad(outbox_id=outbox_id, user_id=account.user_id)
    ciphertext = encrypt_text(raw, associated_data=aad)
    raw = ""  # drop plaintext ASAP
    row = GmailRevokeOutbox(
        id=outbox_id,
        user_id=account.user_id,
        token_ciphertext=ciphertext,
        status="pending",
        attempts=0,
        max_attempts=_max_attempts(),
        created_at=now(),
        expires_at=now() + _ttl(),
        next_attempt_at=now(),
    )
    db.add(row)
    _delete_gmail_local(db, account.user_id)
    return row


def _delete_gmail_local(db: Session, user_id: UUID) -> None:
    for row in db.scalars(select(GmailScan).where(GmailScan.user_id == user_id)).all():
        db.delete(row)
    for row in db.scalars(select(GmailOauthState).where(GmailOauthState.user_id == user_id)).all():
        db.delete(row)
    account = db.scalar(select(GmailAccount).where(GmailAccount.user_id == user_id))
    if account is not None:
        db.delete(account)


def claim_next(db: Session, worker_id: str) -> Optional[GmailRevokeOutbox]:
    """Atomically claim one pending outbox row using SKIP LOCKED."""
    moment = now()
    row = db.scalar(
        select(GmailRevokeOutbox)
        .where(
            GmailRevokeOutbox.status == "pending",
            GmailRevokeOutbox.token_ciphertext != "",
            GmailRevokeOutbox.expires_at > moment,
            (GmailRevokeOutbox.next_attempt_at.is_(None)) | (GmailRevokeOutbox.next_attempt_at <= moment),
            GmailRevokeOutbox.attempts < GmailRevokeOutbox.max_attempts,
        )
        .order_by(GmailRevokeOutbox.created_at)
        .with_for_update(skip_locked=True)
        .limit(1)
    )
    if row is None:
        return None
    row.status = "in_progress"
    row.locked_at = moment
    row.locked_by = (worker_id or "")[:64]
    db.flush()
    return row


def _wipe_ciphertext(row: GmailRevokeOutbox) -> None:
    row.token_ciphertext = ""
    row.locked_at = None
    row.locked_by = ""


def complete_success(row: GmailRevokeOutbox) -> None:
    _wipe_ciphertext(row)
    row.status = "done"
    row.completed_at = now()
    row.last_error_category = ""


def complete_expired(row: GmailRevokeOutbox, category: str) -> None:
    _wipe_ciphertext(row)
    row.status = "expired"
    row.completed_at = now()
    row.last_error_category = (category or "expired")[:64]


def complete_failed(row: GmailRevokeOutbox, category: str) -> None:
    _wipe_ciphertext(row)
    row.status = "failed"
    row.completed_at = now()
    row.last_error_category = (category or "failed")[:64]


def schedule_retry(row: GmailRevokeOutbox, category: str) -> None:
    row.attempts += 1
    row.last_error_category = (category or "retry")[:64]
    row.locked_at = None
    row.locked_by = ""
    if row.attempts >= row.max_attempts or row.expires_at <= now():
        complete_failed(row, category)
        return
    row.status = "pending"
    row.next_attempt_at = now() + timedelta(seconds=backoff_seconds(row.attempts))


def process_one(db: Session, row: GmailRevokeOutbox) -> str:
    """Decrypt in memory, revoke at Google, wipe ciphertext. Never restores gmail_accounts."""
    if row.expires_at <= now():
        complete_expired(row, "ttl_elapsed")
        db.commit()
        return "expired"

    if not row.token_ciphertext:
        complete_failed(row, "missing_ciphertext")
        db.commit()
        return "failed"

    try:
        token = decrypt_text(row.token_ciphertext, associated_data=revoke_aad(outbox_id=row.id, user_id=row.user_id))
    except AppError:
        complete_failed(row, "decrypt_failed")
        db.commit()
        logger.info("gmail_revoke decrypt_failed outbox_id=%s category=decrypt_failed", row.id)
        return "failed"

    category = revoke_token(token, timeout=_timeout())
    token = ""  # drop plaintext
    if category in {"success", "already_revoked", "empty"}:
        complete_success(row)
        db.commit()
        logger.info("gmail_revoke completed outbox_id=%s category=%s", row.id, category)
        return "done"

    schedule_retry(row, category)
    db.commit()
    logger.info("gmail_revoke retry outbox_id=%s category=%s attempts=%s", row.id, category, row.attempts)
    return row.status


def expire_stale(db: Session) -> int:
    moment = now()
    rows = db.scalars(
        select(GmailRevokeOutbox).where(
            GmailRevokeOutbox.status.in_(("pending", "in_progress")),
            GmailRevokeOutbox.expires_at <= moment,
        )
    ).all()
    count = 0
    for row in rows:
        complete_expired(row, "ttl_elapsed")
        count += 1
    if count:
        db.commit()
    return count


def reclaim_stale_locks(db: Session, *, older_than: Optional[timedelta] = None) -> int:
    """Return crashed in_progress rows to pending after the lock lease expires."""
    minutes = max(1, int(settings.gmail_revoke_lock_lease_minutes or 15))
    lease = older_than if older_than is not None else timedelta(minutes=minutes)
    cutoff = now() - lease
    rows = db.scalars(
        select(GmailRevokeOutbox).where(
            GmailRevokeOutbox.status == "in_progress",
            GmailRevokeOutbox.locked_at.is_not(None),
            GmailRevokeOutbox.locked_at < cutoff,
            GmailRevokeOutbox.expires_at > now(),
            GmailRevokeOutbox.token_ciphertext != "",
        )
    ).all()
    for row in rows:
        row.status = "pending"
        row.locked_at = None
        row.locked_by = ""
        # Crash reclaim is not a Google failure — do not bump attempts.
    if rows:
        db.commit()
        logger.info("gmail_revoke reclaim_stale count=%s lease_minutes=%s", len(rows), minutes)
    return len(rows)


def process_batch(db: Session, *, limit: int = 20, worker_id: Optional[str] = None) -> dict:
    """Process up to `limit` outbox rows. Safe to call manually in a test environment."""
    worker = worker_id or f"worker-{secrets.token_hex(4)}"
    expire_stale(db)
    reclaim_stale_locks(db)
    results = {"done": 0, "failed": 0, "expired": 0, "pending": 0, "in_progress": 0}
    for _ in range(max(1, limit)):
        row = claim_next(db, worker)
        if row is None:
            break
        db.commit()  # release claim visibility
        claimed = db.get(GmailRevokeOutbox, row.id)
        if claimed is None:
            continue
        status = process_one(db, claimed)
        results[status] = results.get(status, 0) + 1
    return results


def run_worker_once(*, limit: int = 20) -> dict:
    """Entry point for manual/test/ops invocation (one batch)."""
    from app.core.database import SessionLocal

    db = SessionLocal()
    try:
        return process_batch(db, limit=limit)
    finally:
        db.close()
