"""Retention apply path — isolated DB; kill switch OFF only inside these tests."""

from __future__ import annotations

import base64
import os
from datetime import timedelta
from urllib.parse import urlparse, urlunparse

import pytest
from sqlalchemy import create_engine, func, select, text
from sqlalchemy.orm import sessionmaker

from app.core.config import settings
from app.core.security import hash_password
from app.models import (
    AuditLog,
    GmailOauthState,
    LoginActivity,
    OtpSecurityEvent,
    OtpVerification,
    PasswordReset,
    SecurityScan,
    User,
    UserSession,
)
from app.services.gmail.crypto import encrypt_text
from app.services.retention import apply_deletes, preview, with_advisory_lock

KEY = base64.urlsafe_b64encode(os.urandom(32)).decode()
TEST_DB_NAME = "cybersense_retention_test"


def _owner_url() -> str:
    return settings.database_url


def _test_url() -> str:
    parts = urlparse(settings.database_url)
    return urlunparse((parts.scheme, parts.netloc, f"/{TEST_DB_NAME}", "", "", ""))


def _ensure_test_db() -> None:
    admin = create_engine(_owner_url(), isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        exists = conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": TEST_DB_NAME}).first()
        if exists is None:
            conn.execute(text(f'CREATE DATABASE "{TEST_DB_NAME}"'))
    admin.dispose()


@pytest.fixture(scope="module")
def engine():
    _ensure_test_db()
    eng = create_engine(_test_url(), pool_pre_ping=True)
    from app.core.database import Base
    import app.models.entities  # noqa: F401

    with eng.begin() as conn:
        conn.execute(text("DROP SCHEMA public CASCADE"))
        conn.execute(text("CREATE SCHEMA public"))
    Base.metadata.create_all(bind=eng)
    yield eng
    eng.dispose()


@pytest.fixture()
def db(engine, monkeypatch):
    monkeypatch.setattr(settings, "gmail_token_key", KEY)
    monkeypatch.setattr(settings, "retention_kill_switch", False)
    monkeypatch.setattr(settings, "retention_dry_run_default", True)
    Session = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)
    session = Session()
    for table in (
        "gmail_scans",
        "gmail_oauth_states",
        "gmail_accounts",
        "security_scans",
        "password_resets",
        "otp_security_events",
        "otp_verifications",
        "login_activities",
        "privacy_acceptances",
        "user_sessions",
        "audit_logs",
        "users",
    ):
        session.execute(text(f"TRUNCATE TABLE {table} CASCADE"))
    session.commit()
    yield session
    session.close()


def _user(db, email: str, phone: str) -> User:
    user = User(
        full_name="Ret User",
        email=email,
        country_code="+968",
        phone_national=phone,
        phone_e164=f"+968{phone}",
        password_hash=hash_password("User#2026"),
        is_active=True,
        is_banned=False,
        is_verified=True,
    )
    db.add(user)
    db.flush()
    return user


def test_apply_deletes_old_rows_keeps_active(db):
    from app.services import retention as retention_mod

    user = _user(db, "apply@example.com", "71119901")
    old = retention_mod.now() - timedelta(days=40)
    ancient = retention_mod.now() - timedelta(days=120)
    active_exp = retention_mod.now() + timedelta(days=1)

    db.add(
        UserSession(
            user_id=user.id,
            refresh_token_hash="a" * 64,
            device_name="old",
            ip_address="",
            user_agent="",
            last_used_at=old,
            expires_at=old,
            revoked_at=None,
        )
    )
    db.add(
        UserSession(
            user_id=user.id,
            refresh_token_hash="b" * 64,
            device_name="live",
            ip_address="",
            user_agent="",
            last_used_at=retention_mod.now(),
            expires_at=active_exp,
            revoked_at=None,
        )
    )
    db.add(
        OtpVerification(
            user_id=user.id,
            phone_e164=user.phone_e164,
            purpose="login",
            code_hash="c" * 64,
            max_attempts=3,
            pending_payload={},
            sent_at=old,
            expires_at=old,
            status="expired",
            created_at=old,
        )
    )
    db.add(
        OtpVerification(
            user_id=user.id,
            phone_e164=user.phone_e164,
            purpose="login",
            code_hash="d" * 64,
            max_attempts=3,
            pending_payload={},
            sent_at=retention_mod.now(),
            expires_at=active_exp,
            status="active",
        )
    )
    db.add(
        PasswordReset(
            user_id=user.id,
            token_hash="e" * 64,
            expires_at=old,
            completed_at=old,
        )
    )
    db.add(
        GmailOauthState(
            user_id=user.id,
            state_hash="f" * 64,
            verifier_encrypted=encrypt_text("v"),
            expires_at=old,
            used_at=old,
        )
    )
    db.add(
        LoginActivity(
            user_id=user.id,
            email=user.email,
            success=True,
            ip_address="",
            device_name="",
            user_agent="",
            created_at=ancient,
        )
    )
    db.add(
        SecurityScan(
            user_id=user.id,
            kind="link",
            preview="https://example.com",
            level="low",
            verdict="Safe",
            findings=[],
            providers=[],
            summary="",
            created_at=ancient,
        )
    )
    db.add(
        OtpSecurityEvent(
            phone_e164=user.phone_e164,
            purpose="login",
            kind="verified",
            ip_address="",
            created_at=ancient,
        )
    )
    db.add(
        AuditLog(
            actor_user_id=user.id,
            action="test.keep",
            target_type="user",
            target_id=str(user.id),
            metadata_json={"purpose": "retention"},
            created_at=ancient,
        )
    )
    db.commit()

    report = with_advisory_lock(db, apply_deletes)
    assert report.kill_switch is False
    assert report.applied is True
    assert report.dry_run is False

    sessions = db.scalars(select(UserSession).where(UserSession.user_id == user.id)).all()
    assert len(sessions) == 1
    assert sessions[0].device_name == "live"

    otps = db.scalars(select(OtpVerification).where(OtpVerification.user_id == user.id)).all()
    assert len(otps) == 1
    assert otps[0].status == "active"

    assert db.scalar(select(func.count()).select_from(PasswordReset)) == 0
    assert db.scalar(select(func.count()).select_from(GmailOauthState)) == 0
    assert db.scalar(select(func.count()).select_from(LoginActivity)) == 0
    assert db.scalar(select(func.count()).select_from(SecurityScan)) == 0
    assert db.scalar(select(func.count()).select_from(OtpSecurityEvent)) == 0
    assert db.scalar(select(func.count()).select_from(AuditLog)) == 1


def test_kill_switch_still_refuses(db, monkeypatch):
    monkeypatch.setattr(settings, "retention_kill_switch", True)
    user = _user(db, "refuse@example.com", "71119902")
    from app.services import retention as retention_mod

    old = retention_mod.now() - timedelta(days=40)
    db.add(
        UserSession(
            user_id=user.id,
            refresh_token_hash="g" * 64,
            device_name="old",
            ip_address="",
            user_agent="",
            last_used_at=old,
            expires_at=old,
        )
    )
    db.commit()
    refused = apply_deletes(db)
    assert refused.applied is False
    assert refused.dry_run is True
    assert db.scalar(select(func.count()).select_from(UserSession)) == 1


def test_preview_counts_expired_never_revoked(db):
    from app.services import retention as retention_mod

    user = _user(db, "prev@example.com", "71119903")
    old = retention_mod.now() - timedelta(days=40)
    db.add(
        UserSession(
            user_id=user.id,
            refresh_token_hash="h" * 64,
            device_name="expired",
            ip_address="",
            user_agent="",
            last_used_at=old,
            expires_at=old,
            revoked_at=None,
        )
    )
    db.commit()
    report = preview(db, dry_run=True)
    sessions = next(c for c in report.candidates if c.table == "user_sessions")
    assert sessions.count >= 1
