"""Phase 6: headers, request ids, rate limits, structured logging."""

from __future__ import annotations

import json
import logging

import pytest
from fastapi import FastAPI
from fastapi.testclient import TestClient

from app.core import config as config_mod
from app.core.logging import StructuredFormatter, configure_logging
from app.core.request_context import set_request_id
from app.middleware import RateLimitMiddleware, RequestContextMiddleware, SecurityHeadersMiddleware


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


def _tiny_app() -> TestClient:
    app = FastAPI()
    app.add_middleware(SecurityHeadersMiddleware)
    app.add_middleware(RateLimitMiddleware)
    app.add_middleware(RequestContextMiddleware)

    @app.get("/api/v1/health")
    def health():
        return {"status": "ok"}

    @app.get("/api/v1/auth/login")
    def login_probe():
        return {"ok": True}

    @app.get("/api/v1/ping")
    def ping():
        return {"ok": True}

    return TestClient(app)


def test_security_headers_and_request_id_echo(patch_settings):
    patch_settings(debug=True, rate_limit_enabled=False)
    client = _tiny_app()
    response = client.get("/api/v1/ping", headers={"X-Request-ID": "req-test-123"})
    assert response.status_code == 200
    assert response.headers["X-Request-ID"] == "req-test-123"
    assert response.headers["X-Content-Type-Options"] == "nosniff"
    assert response.headers["X-Frame-Options"] == "DENY"
    assert response.headers["Referrer-Policy"] == "no-referrer"
    assert response.headers["Cache-Control"] == "no-store"
    assert "Strict-Transport-Security" not in response.headers


def test_hsts_when_debug_false(patch_settings):
    patch_settings(debug=False, rate_limit_enabled=False)
    client = _tiny_app()
    response = client.get("/api/v1/ping")
    assert response.headers["Strict-Transport-Security"].startswith("max-age=")


def test_rate_limit_blocks_auth_burst(patch_settings):
    patch_settings(
        rate_limit_enabled=True,
        rate_limit_auth_max=3,
        rate_limit_auth_window_seconds=60,
        rate_limit_max=1000,
        rate_limit_window_seconds=60,
    )
    client = _tiny_app()
    assert client.get("/api/v1/auth/login").status_code == 200
    assert client.get("/api/v1/auth/login").status_code == 200
    assert client.get("/api/v1/auth/login").status_code == 200
    blocked = client.get("/api/v1/auth/login")
    assert blocked.status_code == 429
    assert blocked.json()["detail"]["code"] == "RATE_LIMITED"
    assert client.get("/api/v1/health").status_code == 200


def test_structured_formatter_redacts_secret_extras():
    configure_logging(debug=True)
    set_request_id("abc123")
    record = logging.LogRecord(
        name="test",
        level=logging.INFO,
        pathname=__file__,
        lineno=1,
        msg="hello",
        args=(),
        exc_info=None,
    )
    record.password = "should-not-appear"
    record.user_id = "u1"
    text = StructuredFormatter().format(record)
    payload = json.loads(text)
    assert payload["request_id"] == "abc123"
    assert payload["password"] == "[redacted]"
    assert payload["user_id"] == "u1"
    assert "should-not-appear" not in text
    set_request_id(None)
