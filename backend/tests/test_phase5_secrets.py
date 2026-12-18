"""Phase 5: centralized secrets, optional integrations, production gates."""

from __future__ import annotations

import base64
import os

import pytest

from app.core.config import Settings


def _b64_key(nbytes: int = 32) -> str:
    return base64.urlsafe_b64encode(os.urandom(nbytes)).decode()


def _prod_kwargs(**extra) -> dict:
    base = dict(
        debug=False,
        expose_dev_otp=False,
        auto_create_tables=False,
        jwt_secret="j" * 40,
        otp_pepper="p" * 40,
        cors_origins="https://app.example",
        otp_provider="mock",
        app_database_url="postgresql+psycopg://cybersense_app:x@localhost:5432/cybersense",
        google_client_id="",
        google_client_secret="",
        gmail_token_key="",
    )
    base.update(extra)
    return base


def test_ollama_aliases_fill_qwen_when_empty():
    settings = Settings(
        qwen_base_url="",
        qwen_model_name="",
        ollama_base_url="http://127.0.0.1:11434",
        ollama_model="qwen2.5",
    )
    assert settings.qwen_base_url == "http://127.0.0.1:11434"
    assert settings.qwen_model_name == "qwen2.5"


def test_qwen_values_win_over_ollama_aliases():
    settings = Settings(
        qwen_base_url="http://qwen.local",
        qwen_model_name="qwen-a",
        ollama_base_url="http://ollama.local",
        ollama_model="ollama-b",
    )
    assert settings.qwen_base_url == "http://qwen.local"
    assert settings.qwen_model_name == "qwen-a"


def test_integration_status_marks_empty_keys_unavailable():
    settings = Settings(
        virustotal_api_key="",
        google_safe_browsing_api_key="",
        safe_browsing_api_key="",
        whois_api_key="",
        qwen_base_url="",
        qwen_model_name="",
        gnews_api_key="",
        google_client_id="",
        google_client_secret="",
        gmail_token_key="",
    )
    status = settings.integration_status()
    assert status["virustotal"] == "unavailable"
    assert status["safe_browsing"] == "unavailable"
    assert status["whois"] == "unavailable"
    assert status["qwen"] == "unavailable"
    assert status["gmail"] == "unavailable"


def test_repr_redacts_secret_values():
    settings = Settings(jwt_secret="super-secret-value-never-log", virustotal_api_key="vt-secret")
    text = repr(settings)
    assert "super-secret-value-never-log" not in text
    assert "vt-secret" not in text
    assert "jwt_secret=set" in text
    assert "virustotal_api_key=set" in text


def test_assert_safe_rejects_fernet_key(monkeypatch):
    monkeypatch.setenv("FERNET_KEY", "legacy-not-allowed")
    settings = Settings(**_prod_kwargs())
    with pytest.raises(RuntimeError, match="FERNET_KEY"):
        settings.assert_safe()


def test_assert_safe_requires_app_database_url_in_production():
    settings = Settings(**_prod_kwargs(app_database_url=""))
    with pytest.raises(RuntimeError, match="APP_DATABASE_URL"):
        settings.assert_safe()


def test_assert_safe_rejects_short_secrets():
    settings = Settings(**_prod_kwargs(jwt_secret="short", otp_pepper="also-short-but-not-32"))
    with pytest.raises(RuntimeError, match="32"):
        settings.assert_safe()


def test_assert_safe_rejects_partial_gmail_config():
    settings = Settings(
        **_prod_kwargs(
            google_client_id="client",
            google_client_secret="",
            gmail_token_key=_b64_key(),
        )
    )
    with pytest.raises(RuntimeError, match="partially configured"):
        settings.assert_safe()


def test_assert_safe_rejects_invalid_gmail_token_key():
    settings = Settings(
        **_prod_kwargs(
            google_client_id="client",
            google_client_secret="secret",
            gmail_token_key="not-valid-base64-key",
        )
    )
    with pytest.raises(RuntimeError, match="GMAIL_TOKEN_KEY"):
        settings.assert_safe()


def test_assert_safe_accepts_valid_gmail_bundle():
    key = _b64_key()
    settings = Settings(
        **_prod_kwargs(
            google_client_id="client",
            google_client_secret="secret",
            gmail_token_key=key,
        )
    )
    settings.assert_safe()
    assert settings.integration_status()["gmail"] == "configured"


def test_gmail_helpers_require_valid_token_key():
    bad = Settings(
        google_client_id="c",
        google_client_secret="s",
        google_redirect_uri="http://127.0.0.1:8000/api/v1/gmail/callback",
        gmail_token_key="short",
    )
    assert bad.gmail_oauth_configured() is True
    assert bad.gmail_token_key_valid() is False
    assert bad.integration_status()["gmail"] == "misconfigured"

    good = Settings(
        google_client_id="c",
        google_client_secret="s",
        google_redirect_uri="http://127.0.0.1:8000/api/v1/gmail/callback",
        gmail_token_key=_b64_key(),
    )
    assert good.gmail_token_key_valid() is True
    assert good.integration_status()["gmail"] == "configured"
