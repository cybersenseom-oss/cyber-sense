"""Phase 14: generic HTTP errors, security event logs, redaction."""

from __future__ import annotations

import json
import logging

import pytest
from fastapi import FastAPI, HTTPException
from fastapi.testclient import TestClient

from app.core import config as config_mod
from app.core.errors import AppError
from app.core.logging import StructuredFormatter, configure_logging, log_security_event
from app.core.request_context import set_request_id
from app.main import _client_http_message, app_error, http_error, unhandled_error, validation_error
from app.middleware import RateLimitMiddleware, RequestContextMiddleware, SecurityHeadersMiddleware
from fastapi.exceptions import RequestValidationError
from starlette.exceptions import HTTPException as StarletteHTTPException
from starlette.requests import Request


@pytest.fixture
def patch_settings():
    original = {}

    def apply(**kwargs):
        for key, value in kwargs.items():
            original[key] = getattr(config_mod.settings, key)
            setattr(config_mod.settings, key, value)

    yield apply
    for key, value in original.items():
        setattr(config_mod.settings, key, value)


def _phase14_app() -> FastAPI:
    app = FastAPI()
    app.add_middleware(SecurityHeadersMiddleware)
    app.add_middleware(RateLimitMiddleware)
    app.add_middleware(RequestContextMiddleware)
    app.add_exception_handler(AppError, app_error)
    app.add_exception_handler(StarletteHTTPException, http_error)
    app.add_exception_handler(RequestValidationError, validation_error)
    app.add_exception_handler(Exception, unhandled_error)

    @app.get("/api/v1/boom-http")
    def boom_http():
        raise HTTPException(status_code=403, detail="raw secret leak should not appear")

    @app.get("/api/v1/boom-app")
    def boom_app():
        raise AppError("INVALID_CREDENTIALS", "Email or password is incorrect", 401)

    @app.get("/api/v1/boom-internal")
    def boom_internal():
        raise RuntimeError("db connection string must stay server-side")

    @app.get("/api/v1/auth/login")
    def login_probe():
        return {"ok": True}

    return app


def test_http_exception_returns_generic_envelope(patch_settings):
    patch_settings(debug=True, rate_limit_enabled=False)
    client = TestClient(_phase14_app(), raise_server_exceptions=False)
    response = client.get("/api/v1/boom-http")
    assert response.status_code == 403
    body = response.json()["detail"]
    assert body["code"] == "FORBIDDEN"
    assert body["message"] == "Access denied"
    assert "raw secret" not in json.dumps(body)
    assert response.headers.get("X-Request-ID")


def test_unhandled_error_is_generic(patch_settings):
    patch_settings(debug=True, rate_limit_enabled=False)
    client = TestClient(_phase14_app(), raise_server_exceptions=False)
    response = client.get("/api/v1/boom-internal")
    assert response.status_code == 500
    body = response.json()["detail"]
    assert body["code"] == "INTERNAL"
    assert "connection string" not in json.dumps(body).lower()


def test_client_http_message_mapping():
    assert _client_http_message(401) == ("UNAUTHORIZED", "Authentication required")
    assert _client_http_message(429)[0] == "RATE_LIMITED"
    assert _client_http_message(500)[0] == "INTERNAL"


def test_security_event_and_redaction(caplog):
    configure_logging(debug=True)
    set_request_id("req-sec-1")
    with caplog.at_level(logging.WARNING, logger="cybersense.security"):
        log_security_event(
            "FAILED_LOGIN",
            "failed_login reason=INVALID_CREDENTIALS",
            failure_reason="INVALID_CREDENTIALS",
            known_account=False,
            password="must-not-appear",
            otp_code="123456",
        )
    assert any("FAILED_LOGIN" in r.getMessage() or getattr(r, "error_category", "") == "FAILED_LOGIN" for r in caplog.records)

    record = logging.LogRecord(
        name="cybersense.security",
        level=logging.WARNING,
        pathname=__file__,
        lineno=1,
        msg="probe",
        args=(),
        exc_info=None,
    )
    record.error_category = "OTP_LOCKED"
    record.jwt = "eyJhbGciOiJIUzI1NiJ9.fake"
    record.email_body = "full body"
    record.challenge_id = "c-1"
    text = StructuredFormatter().format(record)
    payload = json.loads(text)
    assert payload["error_category"] == "OTP_LOCKED"
    assert payload["jwt"] == "[redacted]"
    assert payload["email_body"] == "[redacted]"
    assert payload["challenge_id"] == "c-1"
    assert "eyJhbGciOiJIUzI1NiJ9" not in text
    assert "full body" not in text
    set_request_id(None)


def test_rate_limit_emits_security_log(patch_settings, caplog):
    patch_settings(
        rate_limit_enabled=True,
        rate_limit_auth_max=2,
        rate_limit_auth_window_seconds=60,
        rate_limit_max=1000,
        rate_limit_window_seconds=60,
    )
    client = TestClient(_phase14_app(), raise_server_exceptions=False)
    assert client.get("/api/v1/auth/login").status_code == 200
    assert client.get("/api/v1/auth/login").status_code == 200
    with caplog.at_level(logging.WARNING, logger="cybersense.rate_limit"):
        blocked = client.get("/api/v1/auth/login")
    assert blocked.status_code == 429
    assert blocked.json()["detail"]["code"] == "RATE_LIMITED"
    assert any(getattr(r, "error_category", None) == "RATE_LIMITED" for r in caplog.records)
