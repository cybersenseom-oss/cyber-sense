"""Account lockout after 5 wrong passwords inside a rolling 5-minute window.

OTP lockout and the IP rate limit stay on their own rules. No real message is sent.
"""

from datetime import datetime, timedelta, timezone
from threading import Thread
from uuid import uuid4

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient
from sqlalchemy import func, select, text

from app.core.config import Settings, settings
from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.core.security import hash_password
from app.middleware.rate_limit import RateLimitMiddleware
from app.models import LoginActivity, PasswordLoginFailure, User
from app.services.accounts import AccountService
from app.services.otp_provider import OtpSender

PASSWORD = "User#2026"
WRONG = "not-the-password"


class Clock:
    def __init__(self) -> None:
        self.moment = datetime(2026, 6, 1, 10, 0, tzinfo=timezone.utc)

    def __call__(self) -> datetime:
        return self.moment

    def advance(self, seconds: int) -> None:
        self.moment += timedelta(seconds=seconds)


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


def _service(sender: OtpSender | None = None):
    db = SessionLocal()
    return db, AccountService(db, sender or CaptureSender())


def _phone() -> str:
    return f"7{uuid4().int % 10_000_000:07d}"


def _add_user(db, email: str, phone: str, password: str = PASSWORD) -> User:
    user = User(
        full_name="Lock User",
        email=email,
        country_code="+968",
        phone_national=phone,
        phone_e164=f"+968{phone}",
        password_hash=hash_password(password),
        is_active=True,
        is_banned=False,
        is_verified=True,
    )
    db.add(user)
    db.commit()
    return user


def _wrong(service: AccountService, email: str, password: str = WRONG) -> AppError:
    with pytest.raises(AppError) as caught:
        service.login(email, password, "pytest", "127.0.0.1", "pytest")
    assert password not in caught.value.message
    assert password not in str(caught.value.extra)
    return caught.value


def _count(db, user_id) -> int:
    return int(
        db.scalar(select(func.count()).select_from(PasswordLoginFailure).where(PasswordLoginFailure.user_id == user_id))
        or 0
    )


def _stored_user(db, user_id) -> User:
    db.expire_all()
    return db.get(User, user_id)


def test_four_failures_inside_five_minutes_stay_unlocked(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        for _ in range(4):
            error = _wrong(service, email)
            assert error.code == "INVALID_CREDENTIALS"
            assert error.message == "Email or password is incorrect"
            assert error.status_code == 401
            clock.advance(60)
        stored = _stored_user(db, user.id)
        assert stored.password_locked_until is None
        assert _count(db, user.id) == 4
        with pytest.raises(AppError) as caught:
            service.admin_panel_login(email, "+968", "90000000", "pytest", "127.0.0.1", "pytest")
        assert caught.value.code == "INVALID_CREDENTIALS"
        assert caught.value.message == "Email or phone is incorrect"
        assert _count(db, user.id) == 4
    finally:
        db.close()


def test_fifth_failure_inside_five_minutes_locks_the_account(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"Mix.{phone}@Example.com"
    try:
        user = _add_user(db, email.lower(), phone)
        for _ in range(4):
            assert _wrong(service, email).code == "INVALID_CREDENTIALS"
            clock.advance(60)
        error = _wrong(service, email.lower())
        assert error.code == "ACCOUNT_LOCKED"
        assert error.status_code == 429
        assert error.message.startswith("Your account is temporarily locked due to multiple failed login attempts.")
        assert "Time remaining: 15 minutes." in error.message
        assert error.extra["remaining_lockout_seconds"] == 900
        assert error.extra["retry_after"] == 900
        stored = _stored_user(db, user.id)
        assert stored.password_locked_until is not None
        assert _count(db, user.id) == 5
        assert sender.codes == []
        assert "password" not in {column.name for column in PasswordLoginFailure.__table__.columns}
        activity = db.scalars(select(LoginActivity).where(LoginActivity.user_id == user.id)).all()
        blob = " ".join(f"{row.failure_reason} {row.user_agent} {row.device_name} {row.email}" for row in activity)
        assert WRONG not in blob
    finally:
        db.close()


def test_five_failures_hours_apart_do_not_lock(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        for _ in range(5):
            error = _wrong(service, email)
            assert error.code == "INVALID_CREDENTIALS"
            clock.advance(2 * 60 * 60)
        stored = _stored_user(db, user.id)
        assert stored.password_locked_until is None
        assert _count(db, user.id) == 1
    finally:
        db.close()


def test_failures_older_than_five_minutes_are_excluded(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        clock.advance(301)
        for _ in range(4):
            assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        stored = _stored_user(db, user.id)
        assert stored.password_locked_until is None
        assert _count(db, user.id) == 4
    finally:
        db.close()


def test_correct_password_before_the_fifth_failure_resets_history(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        for _ in range(4):
            assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        challenge = service.login(email, PASSWORD, "pytest", "127.0.0.1", "pytest")
        assert challenge.purpose == "login"
        assert _count(db, user.id) == 0
        assert _stored_user(db, user.id).password_locked_until is None
        for _ in range(4):
            assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        assert _stored_user(db, user.id).password_locked_until is None
        assert _count(db, user.id) == 4
    finally:
        db.close()


def test_correct_password_and_admin_login_are_rejected_during_the_lock(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        service._set_role(user, "admin")
        db.commit()
        for _ in range(4):
            assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        assert _wrong(service, email).code == "ACCOUNT_LOCKED"
        locked_until = _stored_user(db, user.id).password_locked_until
        error = _wrong(service, email, PASSWORD)
        assert error.code == "ACCOUNT_LOCKED"
        assert PASSWORD not in error.message
        assert _stored_user(db, user.id).password_locked_until == locked_until
        with pytest.raises(AppError) as caught:
            service.admin_panel_login(email, "+968", phone, "pytest", "127.0.0.1", "pytest")
        assert caught.value.code == "ACCOUNT_LOCKED"
        assert caught.value.extra["remaining_lockout_seconds"] == 900
        assert sender.codes == []
    finally:
        db.close()


def test_login_is_allowed_again_after_fifteen_minutes(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        for _ in range(5):
            _wrong(service, email)
        assert _wrong(service, email, PASSWORD).code == "ACCOUNT_LOCKED"
        clock.advance(899)
        assert _wrong(service, email, PASSWORD).code == "ACCOUNT_LOCKED"
        clock.advance(1)
        challenge = service.login(email, PASSWORD, "pytest", "127.0.0.1", "pytest")
        assert challenge.purpose == "login"
        stored = _stored_user(db, user.id)
        assert stored.password_locked_until is None
        assert _count(db, user.id) == 0
        assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        assert _stored_user(db, user.id).password_locked_until is None
    finally:
        db.close()


def test_lockout_survives_a_new_service(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        for _ in range(5):
            _wrong(service, email)
        assert _stored_user(db, user.id).password_locked_until is not None
    finally:
        db.close()
    restarted_db, restarted = _service()
    try:
        error = _wrong(restarted, email, PASSWORD)
        assert error.code == "ACCOUNT_LOCKED"
        assert error.extra["remaining_lockout_seconds"] == 900
    finally:
        restarted_db.close()


def test_concurrent_failures_cannot_pass_the_threshold():
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        user_id = user.id
    finally:
        db.close()
    errors: list[str] = []

    def attempt() -> None:
        local, worker = _service()
        try:
            worker.login(email, WRONG, "pytest", "127.0.0.1", "pytest")
            errors.append("ACCEPTED")
        except AppError as exc:
            assert WRONG not in exc.message
            errors.append(exc.code)
        except Exception as exc:  # pragma: no cover - failure detail for the assertion below
            errors.append(type(exc).__name__)
        finally:
            local.close()

    threads = [Thread(target=attempt) for _ in range(8)]
    for thread in threads:
        thread.start()
    for thread in threads:
        thread.join()
    assert errors.count("INVALID_CREDENTIALS") == 4
    assert errors.count("ACCOUNT_LOCKED") == 4
    assert "ACCEPTED" not in errors
    check, _service_unused = _service()
    try:
        stored = check.get(User, user_id)
        assert stored.password_locked_until is not None
        assert _count(check, user_id) == 5
    finally:
        check.close()


def test_unknown_email_stays_on_the_same_credentials_message(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service()
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        known = _wrong(service, email)
        missing = _wrong(service, f"missing-{phone}@example.com")
        assert known.code == missing.code == "INVALID_CREDENTIALS"
        assert known.message == missing.message == "Email or password is incorrect"
        assert _count(db, user.id) == 1
        assert db.scalar(select(func.count()).select_from(PasswordLoginFailure)) >= 1
        missing_rows = db.scalar(
            select(func.count()).select_from(PasswordLoginFailure).where(PasswordLoginFailure.user_id.is_(None))
        )
        assert missing_rows in (None, 0)
    finally:
        db.close()


def test_otp_lockout_and_ip_rate_limit_stay_unchanged():
    fields = Settings.model_fields
    assert fields["otp_max_attempts"].default == 3
    assert fields["otp_lockout_seconds"].default == 900
    assert fields["otp_max_resends"].default == 3
    assert fields["rate_limit_auth_max"].default == 30
    assert fields["rate_limit_auth_window_seconds"].default == 60
    assert fields["rate_limit_max"].default == 120
    assert fields["rate_limit_window_seconds"].default == 60

    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        user = _add_user(db, email, phone)
        assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        assert _wrong(service, email).code == "INVALID_CREDENTIALS"
        challenge = service.register("Otp User", f"otp-{phone}@example.com", "+968", _phone(), PASSWORD, "127.0.0.1")
        for _ in range(3):
            with pytest.raises(AppError) as caught:
                service.verify(challenge.challenge_id, "000000", "pytest", "127.0.0.1", "pytest")
        assert caught.value.code == "OTP_LOCKED"
        assert caught.value.extra["remaining_lockout_seconds"] == 900
        assert _stored_user(db, user.id).password_locked_until is None
        assert _count(db, user.id) == 2
        assert _wrong(service, email).code == "INVALID_CREDENTIALS"
    finally:
        db.close()

    previous = (
        settings.rate_limit_enabled,
        settings.rate_limit_auth_max,
        settings.rate_limit_auth_window_seconds,
        settings.rate_limit_max,
        settings.rate_limit_window_seconds,
    )
    settings.rate_limit_enabled = True
    settings.rate_limit_auth_max = 30
    settings.rate_limit_auth_window_seconds = 60
    settings.rate_limit_max = 120
    settings.rate_limit_window_seconds = 60
    try:
        app = FastAPI()
        app.add_middleware(RateLimitMiddleware)

        @app.get("/api/v1/auth/login")
        def login_probe():
            return {"ok": True}

        @app.get("/api/v1/health")
        def health():
            return {"ok": True}

        client = TestClient(app)
        for _ in range(30):
            assert client.get("/api/v1/auth/login").status_code == 200
        blocked = client.get("/api/v1/auth/login")
        assert blocked.status_code == 429
        assert blocked.json()["detail"]["code"] == "RATE_LIMITED"
        assert client.get("/api/v1/health").status_code == 200
    finally:
        (
            settings.rate_limit_enabled,
            settings.rate_limit_auth_max,
            settings.rate_limit_auth_window_seconds,
            settings.rate_limit_max,
            settings.rate_limit_window_seconds,
        ) = previous
