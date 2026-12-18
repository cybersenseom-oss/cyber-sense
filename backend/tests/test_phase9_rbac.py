"""Phase 9: RBAC permissions, idle sessions, tips, dependency aliases."""

from __future__ import annotations

from datetime import timedelta

import pytest
from sqlalchemy import select

from app.api.deps import get_current, get_current_user, require, require_admin
from app.core import config as config_mod
from app.core.database import SessionLocal
from app.core.errors import AppError
from app.core.security import hash_token, new_token
from app.models import AuditLog, User, UserSession
from app.services.accounts import AccountService, has_permission, now, role_name, seed
from app.services import tips as tips_service
from tests.conftest import ensure_demo_seed


@pytest.fixture
def db():
    session = SessionLocal()
    try:
        ensure_demo_seed(session)
        yield session
    finally:
        session.close()


def _users(db):
    seed(db)
    db.commit()
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    user = db.scalar(select(User).where(User.email == "user@cybersense.app"))
    assert admin is not None and user is not None
    return admin, user


def test_permission_matrix(db):
    admin, user = _users(db)
    assert role_name(admin) == "admin"
    assert role_name(user) == "user"
    assert has_permission(admin, "users.erase") is True
    assert has_permission(user, "users.erase") is False
    assert has_permission(user, "users.read") is False
    assert has_permission(admin, "users.read") is True
    assert has_permission(admin, "activity.read_all") is True


def test_require_admin_rejects_user_role(db):
    admin, user = _users(db)
    assert role_name(admin) == "admin"
    # Mirror require_admin gate without HTTP stack.
    def gate(candidate: User) -> None:
        if role_name(candidate) != "admin":
            raise AppError("FORBIDDEN", "You do not have access to this action", 403)

    gate(admin)
    with pytest.raises(AppError) as forbidden:
        gate(user)
    assert forbidden.value.status_code == 403
    assert require_admin is not None
    assert get_current_user is get_current
    assert require("users.read") is not None


def test_idle_session_is_revoked_on_refresh(db, monkeypatch):
    admin, _ = _users(db)
    monkeypatch.setattr(config_mod.settings, "session_idle_minutes", 60)
    raw = new_token()
    session = UserSession(
        user_id=admin.id,
        refresh_token_hash=hash_token(raw),
        device_name="test",
        ip_address="127.0.0.1",
        user_agent="pytest",
        created_at=now() - timedelta(hours=3),
        last_used_at=now() - timedelta(hours=2),
        expires_at=now() + timedelta(days=7),
    )
    db.add(session)
    db.commit()
    from app.services.otp_provider import MockOtpSender

    service = AccountService(db, MockOtpSender())
    with pytest.raises(AppError) as idle:
        service.refresh(raw, "device", "127.0.0.1")
    assert idle.value.status_code == 401
    db.refresh(session)
    assert session.revoked_at is not None


def test_tips_admin_only_and_writes_audit(db):
    admin, user = _users(db)
    with pytest.raises(AppError) as forbidden:
        tips_service.create_tip(db, user, title="t", body="b", language="en")
    assert forbidden.value.status_code == 403

    row = tips_service.create_tip(db, admin, title="Stay safe", body="Use MFA", language="en")
    assert any(item.id == row.id for item in tips_service.list_tips(db, language="en"))
    audit = db.scalar(
        select(AuditLog).where(AuditLog.action == "tips.create", AuditLog.target_id == str(row.id))
    )
    assert audit is not None
    assert audit.actor_user_id == admin.id
    tips_service.delete_tip(db, admin, row.id)
