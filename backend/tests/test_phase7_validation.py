"""Phase 7: schema validation and DNS-safe fetch gate."""

from __future__ import annotations

import socket
from ipaddress import IPv4Address

import pytest
from pydantic import ValidationError

from app.core.validation import destination_is_safe_to_fetch, host_addresses_are_public, require_otp_code, require_scan_target
from app.schemas.common import RegisterRequest, ThreatRequest, VerifyOtpRequest


def test_otp_must_be_six_digits():
    assert require_otp_code("123456") == "123456"
    with pytest.raises(ValueError):
        require_otp_code("12ab56")
    with pytest.raises(ValidationError):
        VerifyOtpRequest(challenge_id="00000000-0000-0000-0000-000000000001", code="abcdef")


def test_threat_request_rejects_dangerous_schemes_and_localhost():
    with pytest.raises(ValidationError):
        ThreatRequest(target="javascript:alert(1)")
    with pytest.raises(ValidationError):
        ThreatRequest(target="data:text/html,hi")
    with pytest.raises(ValidationError):
        ThreatRequest(target="http://127.0.0.1/admin")
    with pytest.raises(ValidationError):
        ThreatRequest(target="http://192.168.1.10/")
    ok = ThreatRequest(target="https://example.com/path")
    assert ok.target.startswith("https://example.com")


def test_register_rejects_bad_phone_shape():
    with pytest.raises(ValidationError):
        RegisterRequest(
            full_name="Test User",
            email="test@example.com",
            country_code="++",
            phone="abc",
            password="User#2026xx",
        )


def test_dns_rebinding_host_is_rejected(monkeypatch):
    def fake_getaddrinfo(host, port, *args, **kwargs):
        assert host == "evil.example"
        return [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("10.0.0.5", 0))]

    monkeypatch.setattr(socket, "getaddrinfo", fake_getaddrinfo)
    assert host_addresses_are_public("evil.example") is False
    assert destination_is_safe_to_fetch("https://evil.example/phish") is False


def test_public_dns_answer_is_accepted(monkeypatch):
    def fake_getaddrinfo(host, port, *args, **kwargs):
        return [(socket.AF_INET, socket.SOCK_STREAM, 6, "", ("93.184.216.34", 0))]

    monkeypatch.setattr(socket, "getaddrinfo", fake_getaddrinfo)
    assert host_addresses_are_public("example.com") is True
    assert destination_is_safe_to_fetch("https://example.com/") is True
    assert IPv4Address("93.184.216.34").is_private is False


def test_require_scan_target_helper():
    assert require_scan_target("example.com") == "example.com"
    assert require_scan_target("https://example.com/a") == "https://example.com/a"
    with pytest.raises(ValueError):
        require_scan_target("file:///etc/passwd")
