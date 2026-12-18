"""Phase 17: tips seed, admin sync gate, news title validation."""

from __future__ import annotations

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import delete, func, select

from app.core.database import SessionLocal
from app.core.errors import AppError
from app.main import app
from app.models import SecurityTip, User
from app.services import tips as tips_service
from app.services.accounts import has_permission, role_name, seed
from app.services.intel import security_feed
from tests.conftest import ensure_demo_seed


@pytest.fixture
def db():
    session = SessionLocal()
    try:
        ensure_demo_seed(session)
        yield session
    finally:
        session.close()


def test_ensure_default_tips_is_idempotent(db):
    db.execute(delete(SecurityTip))
    db.commit()
    tips_service.ensure_default_tips(db)
    db.commit()
    first = db.scalar(select(func.count()).select_from(SecurityTip))
    assert first and first >= 4
    tips_service.ensure_default_tips(db)
    db.commit()
    second = db.scalar(select(func.count()).select_from(SecurityTip))
    assert second == first
    languages = {row.language for row in db.scalars(select(SecurityTip))}
    assert languages >= {"en", "ar"}


def test_seed_includes_default_tips(db):
    db.execute(delete(SecurityTip))
    db.commit()
    seed(db)
    assert db.scalar(select(func.count()).select_from(SecurityTip)) >= 4


def test_admin_news_title_max_200(db):
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    assert admin is not None
    assert has_permission(admin, "users.update")
    with pytest.raises(AppError) as err:
        security_feed.create_admin_news(db, admin, title="x" * 201, content="body text here")
    assert err.value.code == "VALIDATION"


def test_intelligence_sync_requires_admin(db, monkeypatch):
    monkeypatch.setattr("app.api.v1.intel.run_job", lambda source: "ok")
    client = TestClient(app, raise_server_exceptions=False)

    denied = client.post("/api/v1/intelligence/sync", params={"source": "rss"})
    assert denied.status_code in {401, 403}

    user = db.scalar(select(User).where(User.email == "user@cybersense.app"))
    assert user is not None
    assert role_name(user) == "user"
    assert not has_permission(user, "users.update")
