"""Biometric login reuses user_sessions. No biometric data is stored."""

from datetime import timedelta
from uuid import uuid4

import pytest
from sqlalchemy import select, text

from app.core.config import settings
from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.core.security import hash_password, hash_token
from app.models import User, UserSession
from app.services.accounts import AccountService, now
from app.services.otp_provider import OtpSender

PASSWORD = "User#2026"
NEW_PASSWORD = "Next#2026"


class CaptureSender(OtpSender):
    def __init__(self) -> None:
        self.codes: list[str] = []

    def send(self, phone_e164: str, code: str) -> None:
        self.codes.append(code)


def setup_module() -> None:
    import app.models.entities  # noqa: F401

    Base.metadata.create_all(bind=engine)
    with engine.begin() as connection:
        connection.execute(text("ALTER TABLE users ADD COLUMN IF NOT EXISTS password_locked_until TIMESTAMPTZ"))
        connection.execute(
            text("ALTER TABLE user_sessions ADD COLUMN IF NOT EXISTS session_kind VARCHAR(16) NOT NULL DEFAULT 'interactive'")
        )


def _service(sender: OtpSender | None = None):
    db = SessionLocal()
    return db, AccountService(db, sender or CaptureSender())


def _phone() -> str:
    return f"7{uuid4().int % 10_000_000:07d}"


def _add_user(db, email: str, phone: str) -> User:
    user = User(
        full_name="Bio User",
        email=email,
        country_code="+968",
        phone_national=phone,
        phone_e164=f"+968{phone}",
        password_hash=hash_password(PASSWORD),
        is_active=True,
        is_banned=False,
        is_verified=True,
    )
    db.add(user)
    db.commit()
    return user


def _enable(service: AccountService, user: User):
    return service.enable_biometric(user, "pytest", "127.0.0.1", "pytest")


def test_biometric_login_checks_the_session_and_opens_a_normal_one():
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        raw, session_id = _enable(service, user)
        stored = db.get(UserSession, session_id)
        assert stored is not None
        assert stored.session_kind == "biometric"
        assert stored.refresh_token_hash == hash_token(raw)
        assert stored.refresh_token_hash != raw
        assert "face" not in UserSession.__table__.columns
        assert "fingerprint" not in UserSession.__table__.columns

        opened = service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert opened.access_token
        assert opened.refresh_token
        assert opened.refresh_token != raw
        interactive = db.scalar(select(UserSession).where(UserSession.refresh_token_hash == hash_token(opened.refresh_token)))
        assert interactive is not None
        assert interactive.session_kind == "interactive"
        assert interactive.id != session_id

        again = service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert again.refresh_token != raw
        assert db.get(UserSession, session_id).revoked_at is None

        with pytest.raises(AppError) as caught:
            service.refresh(raw, "pytest", "127.0.0.1")
        assert caught.value.code == "UNAUTHORIZED"
        assert db.get(UserSession, session_id).revoked_at is None

        service.logout(interactive.id)
        assert db.get(UserSession, interactive.id).revoked_at is not None
        assert db.get(UserSession, session_id).revoked_at is None
        service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
    finally:
        db.close()


def test_expired_revoked_and_interactive_tokens_are_rejected():
    db, service = _service()
    phone = _phone()
    try:
        user = _add_user(db, f"{phone}@example.com", phone)
        raw, session_id = _enable(service, user)
        session = db.get(UserSession, session_id)
        session.expires_at = now() - timedelta(seconds=1)
        db.commit()
        with pytest.raises(AppError) as expired:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert expired.value.code == "SESSION_EXPIRED"
        assert expired.value.message == "Your session has expired. Please sign in again."

        session.expires_at = now() + timedelta(days=1)
        session.revoked_at = now()
        db.commit()
        with pytest.raises(AppError) as revoked:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert revoked.value.code == "SESSION_EXPIRED"

        challenge = service.login(user.email, PASSWORD, "pytest", "127.0.0.1", "pytest")
        sender = service.sender
        assert sender.codes
        tokens = service.verify(challenge.challenge_id, sender.codes[-1], "pytest", "127.0.0.1", "pytest")
        with pytest.raises(AppError) as wrong_kind:
            service.biometric_login(tokens.refresh_token, "pytest", "127.0.0.1", "pytest")
        assert wrong_kind.value.code == "SESSION_EXPIRED"
    finally:
        db.close()


def test_idle_biometric_session_is_revoked():
    db, service = _service()
    phone = _phone()
    previous = settings.session_idle_minutes
    settings.session_idle_minutes = 1
    try:
        user = _add_user(db, f"{phone}@example.com", phone)
        raw, session_id = _enable(service, user)
        session = db.get(UserSession, session_id)
        session.last_used_at = now() - timedelta(minutes=5)
        db.commit()
        with pytest.raises(AppError) as caught:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert caught.value.code == "SESSION_EXPIRED"
        assert db.get(UserSession, session_id).revoked_at is not None
    finally:
        settings.session_idle_minutes = previous
        db.close()


def test_lockout_ban_and_inactive_still_block_biometric_login():
    db, service = _service()
    phone = _phone()
    try:
        user = _add_user(db, f"{phone}@example.com", phone)
        raw, _session_id = _enable(service, user)
        for _ in range(5):
            with pytest.raises(AppError):
                service.login(user.email, "not-the-password", "pytest", "127.0.0.1", "pytest")
        before = db.scalar(select(UserSession).where(UserSession.user_id == user.id, UserSession.session_kind == "interactive"))
        with pytest.raises(AppError) as locked:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert locked.value.code == "ACCOUNT_LOCKED"
        assert locked.value.status_code == 429
        after = db.scalar(select(UserSession).where(UserSession.user_id == user.id, UserSession.session_kind == "interactive"))
        assert after is before or (after is None and before is None)

        user.password_locked_until = None
        user.is_banned = True
        db.commit()
        with pytest.raises(AppError) as banned:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert banned.value.code == "ACCOUNT_BANNED"

        user.is_banned = False
        user.is_active = False
        db.commit()
        with pytest.raises(AppError) as inactive:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert inactive.value.code == "ACCOUNT_INACTIVE"
    finally:
        db.close()


def test_disable_and_password_change_revoke_only_the_biometric_session():
    db, service = _service()
    phone = _phone()
    try:
        user = _add_user(db, f"{phone}@example.com", phone)
        raw, session_id = _enable(service, user)
        opened = service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        interactive = db.scalar(select(UserSession).where(UserSession.refresh_token_hash == hash_token(opened.refresh_token)))
        other_user = _add_user(db, f"other-{phone}@example.com", _phone())
        _other_raw, other_session = _enable(service, other_user)

        service.disable_biometric(user, interactive.id)
        assert db.get(UserSession, interactive.id).revoked_at is None
        service.disable_biometric(user, other_session)
        assert db.get(UserSession, other_session).revoked_at is None
        service.disable_biometric(user, session_id)
        assert db.get(UserSession, session_id).revoked_at is not None
        assert db.get(UserSession, interactive.id).revoked_at is None
        with pytest.raises(AppError) as caught:
            service.biometric_login(raw, "pytest", "127.0.0.1", "pytest")
        assert caught.value.code == "SESSION_EXPIRED"

        raw2, session2 = _enable(service, user)
        service.change_password(user, PASSWORD, NEW_PASSWORD)
        assert db.get(UserSession, session2).revoked_at is not None
        assert db.get(UserSession, interactive.id).revoked_at is None
        with pytest.raises(AppError):
            service.biometric_login(raw2, "pytest", "127.0.0.1", "pytest")
    finally:
        db.close()


def test_password_login_still_starts_otp():
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        _add_user(db, email, phone)
        challenge = service.login(email, PASSWORD, "pytest", "127.0.0.1", "pytest")
        assert challenge.challenge_id
        assert sender.codes
        tokens = service.verify(challenge.challenge_id, sender.codes[-1], "pytest", "127.0.0.1", "pytest")
        assert tokens.access_token
        assert tokens.refresh_token
    finally:
        db.close()
