from app.core.security import hash_otp, hash_password, normalize_phone, otp_matches, validate_password, verify_password
from app.core.errors import AppError
from app.services import otp_provider
import httpx
import json
import pytest


def test_password_is_argon2_and_not_reversible():
    hashed = hash_password("User#2026")
    assert hashed.startswith("$argon2")
    assert "User#2026" not in hashed
    assert verify_password("User#2026", hashed)
    assert not verify_password("wrong-password", hashed)


def test_otp_is_stored_as_a_hash():
    digest = hash_otp("123456")
    assert digest != "123456"
    assert otp_matches("123456", digest)
    assert not otp_matches("000000", digest)


def test_password_rules_reject_weak_values():
    with pytest.raises(AppError):
        validate_password("password")


def test_oman_alert_number_is_eight_digits_starting_with_7_or_9():
    dial, national, e164 = normalize_phone("+968", "91234567")
    assert (dial, national, e164) == ("+968", "91234567", "+96891234567")
    assert normalize_phone("968", "71234567")[2] == "+96871234567"
    with pytest.raises(AppError):
        normalize_phone("+968", "51234567")
    with pytest.raises(AppError):
        normalize_phone("+968", "9123456")


def test_phone_becomes_e164():
    dial, national, e164 = normalize_phone("+971", "50 000 0002")
    assert dial == "+971"
    assert national == "500000002"
    assert e164 == "+971500000002"


def test_gowa_sender_posts_the_otp_without_a_plus(monkeypatch):
    class _Settings:
        gowa_base_url = "http://gowa.local/"
        gowa_username = "gateway"
        gowa_password = "secret"
        gowa_device_id = "phone-1"
        gowa_otp_message = "رمزك {code}"

    monkeypatch.setattr(otp_provider, "settings", _Settings())
    seen = {}

    def handler(request: httpx.Request) -> httpx.Response:
        seen["url"] = str(request.url)
        seen["device"] = request.headers.get("x-device-id")
        seen["body"] = json.loads(request.read().decode())
        return httpx.Response(200, json={"code": "SUCCESS", "message": "Success", "results": {}})

    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        otp_provider.GowaOtpSender(client).send("+96891234567", "123456")

    assert seen["url"] == "http://gowa.local/send/message"
    assert seen["device"] == "phone-1"
    assert seen["body"]["phone"] == "96891234567"
    assert seen["body"]["message"] == "رمزك 123456"


def test_gowa_sender_rejects_a_failed_gateway_response(monkeypatch):
    class _Settings:
        gowa_base_url = "http://gowa.local"
        gowa_username = "gateway"
        gowa_password = "secret"
        gowa_device_id = ""
        gowa_otp_message = "code {code}"

    monkeypatch.setattr(otp_provider, "settings", _Settings())

    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, json={"code": "INTERNAL_SERVER_ERROR", "message": "not sent"})

    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        with pytest.raises(AppError) as caught:
            otp_provider.GowaOtpSender(client).send("+96871234567", "654321")
    assert caught.value.code == "WHATSAPP_DELIVERY_FAILED"


def test_build_sender_selects_gowa(monkeypatch):
    monkeypatch.setattr(otp_provider.settings, "otp_provider", "gowa")
    assert isinstance(otp_provider.build_sender(), otp_provider.GowaOtpSender)
