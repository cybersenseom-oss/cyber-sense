"""WhatsApp OTP policy. Time and delivery are fake. No real message is sent."""

from datetime import datetime, timedelta, timezone
from threading import Thread
from uuid import uuid4

import pytest
from sqlalchemy import select, text

from app.core.config import settings
from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.core.security import generate_otp, hash_password
from app.models import OtpSecurityEvent, OtpVerification
from app.services.accounts import AccountService
from app.services.otp_provider import OtpSender


class Clock:
    def __init__(self) -> None:
        self.moment = datetime(2026, 6, 1, 12, 0, tzinfo=timezone.utc)

    def __call__(self) -> datetime:
        return self.moment

    def advance(self, seconds: int) -> None:
        self.moment += timedelta(seconds=seconds)


class CaptureSender(OtpSender):
    def __init__(self) -> None:
        self.codes: list[str] = []

    def send(self, phone_e164: str, code: str) -> None:
        self.codes.append(code)


class FailingSender(OtpSender):
    def send(self, phone_e164: str, code: str) -> None:
        raise AppError("WHATSAPP_DELIVERY_FAILED", "WhatsApp rejected the message", 502)


def setup_module() -> None:
    import app.models.entities  # noqa: F401

    Base.metadata.create_all(bind=engine)
    with engine.begin() as connection:
        connection.execute(text("ALTER TABLE otp_verifications ADD COLUMN IF NOT EXISTS blocked_until TIMESTAMPTZ"))
        connection.execute(text("ALTER TABLE otp_verifications ADD COLUMN IF NOT EXISTS status VARCHAR(16) NOT NULL DEFAULT 'active'"))
        connection.execute(text("ALTER TABLE otp_verifications ADD COLUMN IF NOT EXISTS verified_at TIMESTAMPTZ"))
    settings.otp_ttl_seconds = 60
    settings.otp_resend_seconds = 0
    settings.otp_max_attempts = 3
    settings.otp_lockout_seconds = 900
    settings.otp_max_resends = 3
    settings.otp_resend_window_seconds = 900
    settings.otp_ip_limit = 100000


def _service(sender: OtpSender) -> tuple[object, AccountService]:
    db = SessionLocal()
    return db, AccountService(db, sender)


def _phone() -> str:
    return f"7{uuid4().int % 10_000_000:07d}"


def _register(service: AccountService, phone: str):
    return service.register("Test User", f"{phone}@example.com", "+968", phone, "User#2026", "127.0.0.1")


def _row(db, challenge_id) -> OtpVerification:
    return db.get(OtpVerification, challenge_id)


def test_generation_is_six_digits_and_keeps_leading_zeros(monkeypatch):
    seen = set()
    for _ in range(30):
        code = generate_otp()
        assert len(code) == 6
        assert code.isdigit()
        seen.add(code)
    monkeypatch.setattr("app.core.security.secrets.randbelow", lambda _bound: 0)
    assert generate_otp() == "000000"


def test_hash_is_stored_and_initial_send_is_not_a_resend(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        row = _row(db, challenge.challenge_id)
        assert challenge.code == "OTP_SENT"
        assert challenge.remaining_resends == 3
        assert challenge.otp_expires_in_seconds == 60
        assert row.code_hash != sender.codes[0]
        assert sender.codes[0] not in (row.pending_payload or {}).__repr__()
        resent = db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == row.phone_e164, OtpSecurityEvent.kind == "resent"))
        issued = db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == row.phone_e164, OtpSecurityEvent.kind == "issued"))
        assert resent is None
        assert issued is not None
    finally:
        db.close()


def test_correct_code_before_expiry_and_reuse_is_rejected(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        clock.advance(59)
        token = service.verify(challenge.challenge_id, sender.codes[0], "test", "127.0.0.1", "pytest")
        assert token.access_token
        row = _row(db, challenge.challenge_id)
        assert row.status == "verified"
        assert row.verified_at is not None
        with pytest.raises(AppError) as caught:
            service.verify(challenge.challenge_id, sender.codes[0], "test", "127.0.0.1", "pytest")
        assert caught.value.code == "INVALID_OTP"
    finally:
        db.close()


def test_expiry_at_sixty_seconds_does_not_lock(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        clock.advance(60)
        with pytest.raises(AppError) as caught:
            service.verify(challenge.challenge_id, sender.codes[0], "test", "127.0.0.1", "pytest")
        assert caught.value.code == "OTP_EXPIRED"
        row = _row(db, challenge.challenge_id)
        assert row.blocked_until is None
        assert row.status == "expired"
        resent = service.resend(challenge.challenge_id, "127.0.0.1")
        assert resent.code == "OTP_RESENT"
        assert sender.codes[0] != sender.codes[1]
    finally:
        db.close()


def test_three_wrong_attempts_lock_for_fifteen_minutes(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        first = _wrong(service, challenge.challenge_id)
        assert first.value.code == "INVALID_OTP"
        assert first.value.extra["remaining_attempts"] == 2
        second = _wrong(service, challenge.challenge_id)
        assert second.value.extra["remaining_attempts"] == 1
        third = _wrong(service, challenge.challenge_id)
        assert third.value.code == "OTP_LOCKED"
        assert third.value.extra["remaining_lockout_seconds"] == 900
        assert "15 minutes" in third.value.message
        locked_until = _row(db, challenge.challenge_id).blocked_until
        again = _wrong(service, challenge.challenge_id)
        assert again.value.code == "OTP_LOCKED"
        assert _row(db, challenge.challenge_id).blocked_until == locked_until
        with pytest.raises(AppError) as resent:
            service.resend(challenge.challenge_id, "127.0.0.1")
        assert resent.value.code == "OTP_LOCKED"
        clock.advance(900)
        fresh = service.resend(challenge.challenge_id, "127.0.0.1")
        assert fresh.code == "OTP_RESENT"
        assert fresh.remaining_attempts == 3
    finally:
        db.close()


def test_resend_sends_immediately_until_the_limit(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        for _ in range(3):
            challenge = service.resend(challenge.challenge_id, "127.0.0.1")
            assert challenge.code == "OTP_RESENT"
            assert challenge.remaining_resend_cooldown_seconds == 0
        clock.advance(60)
        with pytest.raises(AppError) as limited:
            service.resend(challenge.challenge_id, "127.0.0.1")
        assert limited.value.code == "RESEND_LIMIT_REACHED"
        assert limited.value.extra["remaining_resends"] == 0
        events = db.scalars(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == f"+968{phone}", OtpSecurityEvent.kind == "resent")).all()
        assert len(events) == 3
        for event in events:
            event.created_at = clock.moment - timedelta(minutes=16)
        db.commit()
        allowed = service.resend(challenge.challenge_id, "127.0.0.1")
        assert allowed.code == "OTP_RESENT"
    finally:
        db.close()


def test_new_code_replaces_the_previous_one(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        first = sender.codes[0]
        clock.advance(60)
        service.resend(challenge.challenge_id, "127.0.0.1")
        with pytest.raises(AppError) as caught:
            service.verify(challenge.challenge_id, first, "test", "127.0.0.1", "pytest")
        assert caught.value.code == "INVALID_OTP"
        ok = service.verify(challenge.challenge_id, sender.codes[1], "test", "127.0.0.1", "pytest")
        assert ok.access_token
    finally:
        db.close()


def test_delivery_failure_does_not_keep_a_challenge(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    db, service = _service(FailingSender())
    phone = _phone()
    try:
        with pytest.raises(AppError) as caught:
            _register(service, phone)
        assert caught.value.code == "WHATSAPP_DELIVERY_FAILED"
        row = db.scalar(select(OtpVerification).where(OtpVerification.phone_e164 == f"+968{phone}", OtpVerification.status == "active"))
        assert row is None
        failed = db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == f"+968{phone}", OtpSecurityEvent.kind == "delivery_failed"))
        assert failed is not None
        resent = db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == f"+968{phone}", OtpSecurityEvent.kind == "resent"))
        assert resent is None
    finally:
        db.close()


def test_resend_count_and_lockout_survive_a_new_service(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        service.resend(challenge.challenge_id, "127.0.0.1")
        service.resend(challenge.challenge_id, "127.0.0.1")
        restarted = AccountService(db, sender)
        status = restarted.otp_status(challenge.challenge_id)
        assert status["remaining_resends"] == 1
        assert status["remaining_lockout_seconds"] == 0
        for _ in range(3):
            _wrong(restarted, challenge.challenge_id)
        locked = restarted.otp_status(challenge.challenge_id)
        assert locked["remaining_lockout_seconds"] == 900
        clock.advance(120)
        later = AccountService(db, sender)
        continued = later.otp_status(challenge.challenge_id)
        assert continued["remaining_resends"] == 1
        assert continued["remaining_lockout_seconds"] == 780
        with pytest.raises(AppError) as caught:
            later.resend(challenge.challenge_id, "127.0.0.1")
        assert caught.value.code == "OTP_LOCKED"
        assert caught.value.extra["remaining_lockout_seconds"] == 780
    finally:
        db.close()


def test_lockout_survives_a_new_service(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    try:
        challenge = _register(service, phone)
        for _ in range(3):
            _wrong(service, challenge.challenge_id)
        restarted = AccountService(db, sender)
        with pytest.raises(AppError) as caught:
            restarted.verify(challenge.challenge_id, "000000", "test", "127.0.0.1", "pytest")
        assert caught.value.code == "OTP_LOCKED"
    finally:
        db.close()


def test_concurrent_wrong_codes_cannot_pass_three_attempts(monkeypatch):
    monkeypatch.undo()
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    challenge_id = None
    try:
        challenge = _register(service, phone)
        challenge_id = challenge.challenge_id
        db.close()
        errors = []

        def attempt() -> None:
            local, worker = _service(CaptureSender())
            try:
                worker.verify(challenge_id, "000000", "test", "127.0.0.1", "pytest")
                errors.append("ACCEPTED")
            except AppError as exc:
                errors.append(exc.code)
            finally:
                local.close()

        threads = [Thread(target=attempt) for _ in range(6)]
        for thread in threads:
            thread.start()
        for thread in threads:
            thread.join()
        assert "ACCEPTED" not in errors
        assert errors.count("OTP_LOCKED") >= 1
        check = SessionLocal()
        try:
            row = check.get(OtpVerification, challenge_id)
            assert row.attempts == 3
            assert row.blocked_until is not None
        finally:
            check.close()
    finally:
        if db.is_active:
            db.close()


def test_login_register_and_guest_still_start(monkeypatch):
    clock = Clock()
    monkeypatch.setattr("app.services.accounts.now", clock)
    sender = CaptureSender()
    db, service = _service(sender)
    phone = _phone()
    email = f"{phone}@example.com"
    try:
        created = service.register("New Person", email, "+968", phone, "User#2026")
        assert created.code == "OTP_SENT"
        service.verify(created.challenge_id, sender.codes[0], "test", "10.0.0.8", "pytest")
        clock.advance(60)
        again = service.login(email, "User#2026", "phone", "10.0.0.8", "pytest")
        assert again.code == "OTP_SENT"
        assert again.challenge_id != created.challenge_id
        from fastapi.testclient import TestClient
        from app.main import app

        guest = TestClient(app).post("/api/v1/guest/sessions")
        assert guest.status_code == 200
        assert "token" in guest.json()
    finally:
        db.rollback()
        db.close()


def _wrong(service: AccountService, challenge_id):
    with pytest.raises(AppError) as caught:
        service.verify(challenge_id, "000000", "test", "127.0.0.1", "pytest")
    return caught
