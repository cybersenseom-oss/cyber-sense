"""Route all backend pytest runs to the isolated cybersense_ci database.

This file must not point tests at the live application database.
"""

from __future__ import annotations

import os
from urllib.parse import urlparse, urlunparse

import pytest

CI_DB_NAME = "cybersense_ci"


def _ci_url_from_settings_url(url: str) -> str:
    parts = urlparse(url)
    return urlunparse((parts.scheme, parts.netloc, f"/{CI_DB_NAME}", parts.params, parts.query, parts.fragment))


def pytest_configure(config):
    # Import settings only after we are inside pytest.
    from sqlalchemy import create_engine, text

    from app.core import config as config_mod
    from app.core.config import Settings
    from app.core.database import Base, configure_engine
    import app.models.entities  # noqa: F401

    owner_url = Settings().database_url
    live_name = (urlparse(owner_url).path or "").lstrip("/")
    if live_name == CI_DB_NAME:
        raise RuntimeError("Refusing to use cybersense_ci as the owner DATABASE_URL database")

    ci_url = os.environ.get("CYBERSENSE_CI_DATABASE_URL") or _ci_url_from_settings_url(owner_url)

    # Create DB if missing (owner connection).
    admin = create_engine(owner_url, isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        exists = conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": CI_DB_NAME}).first()
        if exists is None:
            conn.execute(text(f'CREATE DATABASE "{CI_DB_NAME}"'))
    admin.dispose()

    # Point settings + engine at CI DB before test modules import SessionLocal heavily.
    os.environ["DATABASE_URL"] = ci_url
    config_mod.settings = Settings()
    # Avoid flaky 429s from in-process rate limits during the suite.
    config_mod.settings.rate_limit_enabled = False
    configure_engine(ci_url)

    eng = create_engine(ci_url, pool_pre_ping=True)
    # Ensure Phase 4 objects exist for suites that only call create_all partially.
    Base.metadata.create_all(bind=eng)
    with eng.begin() as conn:
        conn.execute(text("ALTER TABLE users ADD COLUMN IF NOT EXISTS password_locked_until TIMESTAMPTZ"))
        conn.execute(
            text(
                "ALTER TABLE user_sessions ADD COLUMN IF NOT EXISTS session_kind VARCHAR(16) NOT NULL DEFAULT 'interactive'"
            )
        )
        conn.execute(
            text(
                """
                DO $$
                BEGIN
                    IF NOT EXISTS (
                        SELECT 1 FROM pg_constraint WHERE conname = 'ck_user_sessions_kind'
                    ) THEN
                        ALTER TABLE user_sessions
                        ADD CONSTRAINT ck_user_sessions_kind
                        CHECK (session_kind IN ('interactive', 'biometric'));
                    END IF;
                END $$;
                """
            )
        )
        conn.execute(text("CREATE TABLE IF NOT EXISTS alembic_version (version_num VARCHAR(32) NOT NULL)"))
        has = conn.execute(text("SELECT version_num FROM alembic_version")).scalar()
        if has != "009_gmail_revoke_outbox":
            conn.execute(text("DELETE FROM alembic_version"))
            conn.execute(text("INSERT INTO alembic_version (version_num) VALUES ('009_gmail_revoke_outbox')"))
    eng.dispose()

    # Baseline seed so legacy suites that expect demo accounts keep working on CI.
    from app.core.database import SessionLocal
    from app.services.accounts import seed

    db = SessionLocal()
    try:
        seed(db)
        db.commit()
    finally:
        db.close()


@pytest.fixture(scope="session")
def ci_database_url():
    from app.core.config import settings

    return settings.database_url


def ensure_demo_seed(session) -> None:
    """Re-apply demo accounts/roles when a suite emptied the CI database."""
    from sqlalchemy import select

    from app.models import User
    from app.services.accounts import seed

    if session.scalar(select(User).where(User.email == "admin@cybersense.app")) is None:
        seed(session)
        session.commit()
