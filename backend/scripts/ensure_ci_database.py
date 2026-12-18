"""Create/reset the isolated CI database used by pytest.

Never targets the live/production DATABASE_URL database name.
Usage:
  PYTHONPATH=. .venv/bin/python scripts/ensure_ci_database.py
"""

from __future__ import annotations

import os
from urllib.parse import urlparse, urlunparse

from sqlalchemy import create_engine, text

from app.core.config import settings
from app.core.database import Base
import app.models.entities  # noqa: F401

CI_DB_NAME = "cybersense_ci"


def ci_url() -> str:
    parts = urlparse(settings.database_url)
    return urlunparse((parts.scheme, parts.netloc, f"/{CI_DB_NAME}", "", "", ""))


def main() -> None:
    owner = create_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    with owner.connect() as conn:
        exists = conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": CI_DB_NAME}).first()
        if exists is None:
            conn.execute(text(f'CREATE DATABASE "{CI_DB_NAME}"'))
    owner.dispose()

    url = ci_url()
    eng = create_engine(url, pool_pre_ping=True)
    with eng.begin() as conn:
        conn.execute(text("DROP SCHEMA public CASCADE"))
        conn.execute(text("CREATE SCHEMA public"))
    Base.metadata.create_all(bind=eng)
    with eng.begin() as conn:
        conn.execute(text("CREATE TABLE IF NOT EXISTS alembic_version (version_num VARCHAR(32) NOT NULL)"))
        conn.execute(text("DELETE FROM alembic_version"))
        conn.execute(text("INSERT INTO alembic_version (version_num) VALUES ('009_gmail_revoke_outbox')"))
    eng.dispose()
    print(f"ok ci_database={CI_DB_NAME} revision=009_gmail_revoke_outbox")
    # Export hint for shells without printing secrets beyond db name
    os.environ["CYBERSENSE_CI_DATABASE_URL"] = url


if __name__ == "__main__":
    main()
