"""Safe tombstone values for account erasure. Never use live Oman phone formats."""

from __future__ import annotations

import secrets
from datetime import datetime, timezone
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.security import hash_password, normalize_phone
from app.models import LoginActivity, User


def now() -> datetime:
    return datetime.now(timezone.utc)


def tombstone_email(user_id: UUID) -> str:
    return f"erased.{user_id}@erased.invalid"


def tombstone_phones(user_id: UUID) -> tuple[str, str, str]:
    """Return (country_code, phone_national, phone_e164) that fail normalize_phone.

    Uses +000 and a hex fragment. These are not valid E.164 Oman numbers and
    must not pass application phone validation if re-submitted through the API.
    """
    fragment = user_id.hex[:12]
    country = "+000"
    national = fragment
    e164 = f"+000{fragment}"
    if len(e164) > 20 or len(national) > 20 or len(country) > 8:
        raise RuntimeError("tombstone phone fields exceed column limits")
    return country, national, e164


def discarded_argon2_hash() -> str:
    """Argon2id hash of a one-time secret that is never stored."""
    secret = secrets.token_urlsafe(48)
    digest = hash_password(secret)
    del secret
    if not digest.startswith("$argon2id$"):
        raise RuntimeError("Anonymization requires Argon2id")
    return digest


def assert_tombstone_phone_rejected(user_id: UUID) -> None:
    country, national, _ = tombstone_phones(user_id)
    try:
        normalize_phone(country, national)
    except AppError:
        return
    raise RuntimeError("Tombstone phone must be rejected by normalize_phone")


def anonymize_user_row(user: User) -> None:
    """Overwrite identity fields on an already-locked user row."""
    assert_tombstone_phone_rejected(user.id)
    country, national, e164 = tombstone_phones(user.id)
    user.full_name = "Deleted User"
    user.email = tombstone_email(user.id)
    user.country_code = country
    user.phone_national = national
    user.phone_e164 = e164
    user.password_hash = discarded_argon2_hash()
    user.anonymized_at = now()
    user.updated_at = now()


def anonymize_login_activities(db: Session, user_id: UUID) -> int:
    rows = db.scalars(select(LoginActivity).where(LoginActivity.user_id == user_id)).all()
    count = 0
    for row in rows:
        row.email = "erased@erased.invalid"
        row.ip_address = ""
        row.device_name = ""
        row.user_agent = ""
        count += 1
    return count
