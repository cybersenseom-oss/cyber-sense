"""New-password policy. Login is not checked against these rules."""

from datetime import timedelta
from uuid import uuid4

import pytest
from sqlalchemy import select

from app.core.config import settings
from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.core.security import hash_password, validate_password, verify_password
from app.models import OtpVerification, PasswordReset, User
from app.schemas.common import LoginRequest, RegisterRequest, UserPublic
from app.services.accounts import AccountService, now as utcnow
from app.services.otp_provider import OtpSender


class CaptureSender(OtpSender):
    def __init__(self) -> None:
        self.codes: list[str] = []

    def send(self, phone_e164: str, code: str) -> None:
        self.codes.append(code)


def setup_module() -> None:
    import app.models.entities  # noqa: F401

    Base.metadata.create_all(bind=engine)


def _phone() -> str:
    return f"7{uuid4().int % 10_000_000:07d}"


def _accounts():
    settings.otp_ip_limit = 100000
    db = SessionLocal()
    sender = CaptureSender()
    return db, AccountService(db, sender), sender


def test_password_hash_is_argon2id_and_is_not_returned_on_the_profile():
    secret = "User#2026"
    hashed = hash_password(secret)
    assert hashed.startswith("$argon2id$")
    assert secret not in hashed
    assert verify_password(secret, hashed)
    assert not verify_password("User#2027", hashed)
    assert "password" not in UserPublic.model_fields
    assert "password_hash" not in UserPublic.model_fields


@pytest.mark.parametrize("password", ["User#2026", "Abcdefg1#2345678", "Admin#2026", "Demo#2026"])
def test_boundary_and_existing_demo_passwords_are_accepted(password: str):
    validate_password(password)
    assert 9 <= len(password) <= 16


def test_every_allowed_symbol_is_accepted():
    for symbol in "~*!@#$%_+?.:;{}":
        validate_password(f"Abcdef1{symbol}x")


@pytest.mark.parametrize(
    "password",
    [
        pytest.param("Abcdef1#", id="shorter-than-9"),
        pytest.param("Abcdefg1#23456789", id="longer-than-16"),
        pytest.param("abcdef1#x", id="no-uppercase"),
        pytest.param("ABCDEF1#X", id="no-lowercase"),
        pytest.param("Abcdefg#x", id="no-number"),
        pytest.param("Abcdefg12", id="no-special"),
        pytest.param("Abcdefg1^", id="unsupported-special"),
        pytest.param("Abcdef1# x", id="space"),
        pytest.param("Abcdef1#\tx", id="tab"),
        pytest.param("Abcdef1#م", id="non-english"),
        pytest.param("Abcdef1#é", id="accented-letter"),
    ],
)
def test_invalid_passwords_are_rejected_without_echoing_the_value(password: str):
    with pytest.raises(AppError) as caught:
        validate_password(password)
    assert caught.value.code == "VALIDATION"
    assert caught.value.status_code == 422
    assert password not in caught.value.message


def test_login_schema_still_accepts_a_password_outside_the_new_policy():
    body = LoginRequest(email="user@cybersense.app", password="password")
    assert body.password == "password"
    RegisterRequest(full_name="Test User", email="policy@example.com", country_code="+968", phone="91234567", password="Abcdefg1#23456789")


def test_login_does_not_apply_the_new_password_policy(monkeypatch):
    def _boom(_password: str) -> None:
        raise AppError("VALIDATION", "should not run on login", 422)

    monkeypatch.setattr("app.services.accounts.validate_password", _boom)
    db, service, _sender = _accounts()
    try:
        with pytest.raises(AppError) as caught:
            service.login("nobody-password-policy@example.com", "short", "test", "127.0.0.1", "pytest")
        assert caught.value.code == "INVALID_CREDENTIALS"
    finally:
        db.close()


def test_registration_stores_a_valid_password_as_argon2id():
    db, service, sender = _accounts()
    phone = _phone()
    secret = "Abcdefg1#2345678"
    try:
        challenge = service.register("Policy User", f"{phone}@example.com", "+968", phone, secret, "127.0.0.1")
        row = db.get(OtpVerification, challenge.challenge_id)
        stored = row.pending_payload["password_hash"]
        assert stored.startswith("$argon2id$")
        assert secret not in stored
        assert "password_hash" not in challenge.model_dump()
        dumped = str(challenge.model_dump())
        assert secret not in dumped
        assert sender.codes
    finally:
        db.close()


def test_registration_rejects_an_invalid_password_before_a_challenge():
    db, service, sender = _accounts()
    phone = _phone()
    try:
        with pytest.raises(AppError) as caught:
            service.register("Policy User", f"{phone}@example.com", "+968", phone, "Abcdefg1^", "127.0.0.1")
        assert caught.value.code == "VALIDATION"
        assert "Abcdefg1^" not in caught.value.message
        assert sender.codes == []
        stored = db.scalar(select(OtpVerification).where(OtpVerification.phone_e164 == f"+968{phone}"))
        assert stored is None
    finally:
        db.close()


def test_password_change_rejects_an_invalid_password_without_replacing_the_hash():
    db, service, sender = _accounts()
    phone = _phone()
    try:
        challenge = service.register("Policy User", f"{phone}@example.com", "+968", phone, "User#2026", "127.0.0.1")
        token = service.verify(challenge.challenge_id, sender.codes[0], "test", "127.0.0.1", "pytest")
        user = db.get(User, token.user.id)
        original = user.password_hash
        assert "password" not in token.user.model_dump()
        with pytest.raises(AppError) as caught:
            service.change_password(user, "User#2026", "Abcdef1# x")
        assert caught.value.code == "VALIDATION"
        assert "Abcdef1# x" not in caught.value.message
        db.refresh(user)
        assert user.password_hash == original
        assert verify_password("User#2026", user.password_hash)
    finally:
        db.close()


def test_fresh_reset_token_changes_the_password_once():
    db, service, sender = _accounts()
    phone = _phone()
    try:
        challenge = service.register("Policy User", f"{phone}@example.com", "+968", phone, "User#2026", "127.0.0.1")
        service.verify(challenge.challenge_id, sender.codes[-1], "test", "127.0.0.1", "pytest")
        reset_challenge = service.forgot_password("+968", phone, "127.0.0.1")
        issued = service.verify(reset_challenge.challenge_id, sender.codes[-1], "test", "127.0.0.1", "pytest")
        raw = issued.reset_token
        assert raw and len(raw) >= 32
        service.reset_password(f"  {raw}  ", "Newpass1#x")
        user = db.scalar(select(User).where(User.phone_e164 == f"+968{phone}"))
        assert verify_password("Newpass1#x", user.password_hash)
        with pytest.raises(AppError) as used:
            service.reset_password(raw, "Otherpass1#x")
        assert used.value.code == "RESET_ALREADY_USED"
    finally:
        db.close()


def test_expired_reset_token_is_rejected():
    db, service, sender = _accounts()
    phone = _phone()
    try:
        challenge = service.register("Policy User", f"{phone}@example.com", "+968", phone, "User#2026", "127.0.0.1")
        service.verify(challenge.challenge_id, sender.codes[-1], "test", "127.0.0.1", "pytest")
        reset_challenge = service.forgot_password("+968", phone, "127.0.0.1")
        issued = service.verify(reset_challenge.challenge_id, sender.codes[-1], "test", "127.0.0.1", "pytest")
        row = db.scalar(select(PasswordReset).where(PasswordReset.user_id == db.scalar(select(User.id).where(User.phone_e164 == f"+968{phone}"))))
        row.expires_at = utcnow() - timedelta(seconds=1)
        db.commit()
        with pytest.raises(AppError) as caught:
            service.reset_password(issued.reset_token, "Newpass1#x")
        assert caught.value.code == "OTP_EXPIRED"
    finally:
        db.close()


def test_password_reset_rejects_an_invalid_password_before_the_token_lookup():
    db, service, _sender = _accounts()
    try:
        with pytest.raises(AppError) as caught:
            service.reset_password("not-a-reset-token", "Abcdefg12")
        assert caught.value.code == "VALIDATION"
        assert caught.value.status_code == 422
        assert "Abcdefg12" not in caught.value.message
    finally:
        db.close()
