"""Fail fast when the database schema cannot support Phase 4 erasure features.

Does not log connection strings, passwords, or host credentials.
"""

from __future__ import annotations

from sqlalchemy import text
from sqlalchemy.engine import Engine
from sqlalchemy.orm import Session

REQUIRED_REVISION = "009_gmail_revoke_outbox"
REQUIRED_USER_COLUMNS = ("erasure_started_at", "anonymized_at")
REQUIRED_TABLES = ("gmail_revoke_outbox",)


class SchemaCompatibilityError(RuntimeError):
    """Raised when the live schema is older than the application expects."""


def _missing_user_columns(conn) -> list[str]:
    missing = []
    for column in REQUIRED_USER_COLUMNS:
        present = conn.execute(
            text(
                "SELECT 1 FROM information_schema.columns "
                "WHERE table_schema = 'public' AND table_name = 'users' AND column_name = :c"
            ),
            {"c": column},
        ).first()
        if present is None:
            missing.append(f"users.{column}")
    return missing


def _missing_tables(conn) -> list[str]:
    missing = []
    for table in REQUIRED_TABLES:
        present = conn.execute(text("SELECT to_regclass(:name)"), {"name": f"public.{table}"}).scalar()
        if present is None:
            missing.append(table)
    return missing


def check_schema_compatibility(bind) -> None:
    """Raise SchemaCompatibilityError with a safe operator message if schema is incomplete."""
    close = False
    if isinstance(bind, Engine):
        conn = bind.connect()
        close = True
    elif isinstance(bind, Session):
        conn = bind.connection()
    else:
        conn = bind
    try:
        missing = _missing_user_columns(conn) + _missing_tables(conn)
        revision = None
        has_version = conn.execute(text("SELECT to_regclass('public.alembic_version')")).scalar()
        if has_version:
            revision = conn.execute(text("SELECT version_num FROM alembic_version")).scalar()
        if missing:
            rev_note = f" Current Alembic revision is '{revision}'." if revision else ""
            raise SchemaCompatibilityError(
                "Database schema is incompatible with this Cyber Sense build. "
                f"Missing: {', '.join(missing)}. "
                f"Apply Alembic revision {REQUIRED_REVISION} with the owner role before starting the API."
                f"{rev_note}"
            )
        if revision and revision != REQUIRED_REVISION:
            # Allow future revisions that still include required objects.
            # Only reject when we know the revision is strictly older than 009.
            known_older = {
                "001_initial",
                "002_news_intel",
                "003_security_news",
                "004_gmail",
                "005_otp_security",
                "006_security_constraints",
                "007_fk_lookup_indexes",
                "008_news_author_set_null",
            }
            if revision in known_older:
                raise SchemaCompatibilityError(
                    "Database schema is incompatible with this Cyber Sense build. "
                    f"Alembic revision is '{revision}', but {REQUIRED_REVISION} is required. "
                    "Apply the pending migration with the owner role before starting the API."
                )
    finally:
        if close:
            conn.close()
