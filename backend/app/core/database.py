from collections.abc import Generator
import sys

from sqlalchemy import create_engine
from sqlalchemy.engine import Engine
from sqlalchemy.orm import DeclarativeBase, Session, sessionmaker

from app.core.config import settings


def resolve_database_url() -> str:
    """Return the SQLAlchemy URL for this process.

    Outside pytest the API must use APP_DATABASE_URL (cybersense_app).
    DATABASE_URL stays for Alembic and is never used as a runtime fallback.
    """
    if "pytest" in sys.modules:
        return settings.database_url
    url = (settings.app_database_url or "").strip()
    if not url:
        raise RuntimeError(
            "APP_DATABASE_URL is required to start the API. "
            "Point it at the limited cybersense_app role. "
            "DATABASE_URL remains for Alembic only and is not used as a fallback."
        )
    return url


engine = create_engine(resolve_database_url(), pool_pre_ping=True)
SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)


class Base(DeclarativeBase):
    pass


def configure_engine(url: str) -> Engine:
    """Rebuild the process engine/session factory (used by isolated pytest)."""
    global engine, SessionLocal
    engine = create_engine(url, pool_pre_ping=True)
    SessionLocal = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)
    return engine


def get_db() -> Generator[Session, None, None]:
    db = SessionLocal()
    try:
        yield db
    finally:
        db.close()
