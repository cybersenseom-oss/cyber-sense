"""Centralized configuration and secret loading for Cyber Sense.

Secrets live only in backend/.env (gitignored). Optional provider keys may be
empty; callers must treat that as unavailable — never as a clean/safe result.

Token encryption uses AES-GCM with GMAIL_TOKEN_KEY (32 raw bytes, url-safe
base64). FERNET_KEY is not supported and must not be set.
"""

from __future__ import annotations

import base64
import logging
import os
from typing import Any

from pydantic import model_validator
from pydantic_settings import BaseSettings, SettingsConfigDict

logger = logging.getLogger("cybersense.config")

# Names that must never appear in logs or health payloads.
_SECRET_FIELD_NAMES = frozenset(
    {
        "database_url",
        "app_database_url",
        "jwt_secret",
        "otp_pepper",
        "whatsapp_token",
        "gowa_password",
        "virustotal_api_key",
        "safe_browsing_api_key",
        "google_safe_browsing_api_key",
        "whois_api_key",
        "gnews_api_key",
        "nvd_api_key",
        "google_client_secret",
        "gmail_token_key",
    }
)


class Settings(BaseSettings):
    model_config = SettingsConfigDict(env_file=".env", extra="ignore")

    app_name: str = "Cyber Sense"
    database_url: str = "postgresql+psycopg://cybersense:cybersense@localhost:5432/cybersense"
    app_database_url: str = ""
    jwt_secret: str = "dev-only-change-me"
    jwt_algorithm: str = "HS256"
    access_token_minutes: int = 15
    refresh_token_days: int = 30
    # Idle session timeout (Phase 9). 0 disables idle checks; absolute expiry still applies.
    session_idle_minutes: int = 10080
    otp_pepper: str = "dev-only-otp-pepper"
    # Phase 8 OTP policy defaults (server is source of truth; persisted in PostgreSQL).
    otp_ttl_seconds: int = 60  # code lifetime
    otp_resend_seconds: int = 0  # resend cooldown
    otp_max_attempts: int = 3  # wrong attempts before lockout
    otp_lockout_seconds: int = 900  # 15 minutes
    otp_max_resends: int = 3  # successful resends inside the window
    otp_resend_window_seconds: int = 900  # rolling 15 minutes
    otp_ip_limit: int = 30
    # Password lockout is separate from the OTP lockout above.
    password_max_failures: int = 5
    password_failure_window_seconds: int = 300
    password_lockout_seconds: int = 900
    policy_version: str = "2026-1"
    guest_session_hours: int = 24
    otp_provider: str = "mock"
    debug: bool = True
    expose_dev_otp: bool = True
    seed_on_startup: bool = True
    auto_create_tables: bool = False
    cors_origins: str = "*"
    whatsapp_token: str = ""
    whatsapp_phone_number_id: str = ""
    whatsapp_template_name: str = "otp_authentication"
    whatsapp_template_lang: str = "en"
    whatsapp_api_version: str = "v21.0"
    whatsapp_template_has_button: bool = True
    gowa_base_url: str = "http://127.0.0.1:3000"
    gowa_username: str = ""
    gowa_password: str = ""
    gowa_device_id: str = ""
    gowa_otp_message: str = (
        "Your Cyber Sense verification code is {code}. Do not share it with anyone. It expires in one minute."
    )
    virustotal_api_key: str = ""
    virustotal_api_url: str = "https://www.virustotal.com/api/v3"
    safe_browsing_api_key: str = ""
    google_safe_browsing_api_key: str = ""
    google_safe_browsing_api_url: str = "https://safebrowsing.googleapis.com/v5"
    whois_api_key: str = ""
    whois_reseller_id: str = ""
    whois_api_url: str = "https://api.who.is/v1"
    # Local model HTTP endpoint (Ollama-compatible). Prefer QWEN_* names.
    qwen_base_url: str = ""
    qwen_model_name: str = ""
    # Aliases accepted from env (OLLAMA_BASE_URL / OLLAMA_MODEL) when QWEN_* empty.
    ollama_base_url: str = ""
    ollama_model: str = ""
    allowlisted_domains: str = ""
    gnews_api_key: str = ""
    gnews_api_url: str = "https://gnews.io/api/v4/search"
    nvd_api_key: str = ""
    nvd_api_url: str = "https://services.nvd.nist.gov/rest/json/cves/2.0"
    cisa_kev_url: str = "https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json"
    epss_api_url: str = "https://api.first.org/data/v1/epss"
    intel_sync_enabled: bool = True
    google_client_id: str = ""
    google_client_secret: str = ""
    google_redirect_uri: str = "http://127.0.0.1:8000/api/v1/gmail/callback"
    google_oauth_scopes: str = "https://www.googleapis.com/auth/gmail.readonly"
    gmail_token_key: str = ""
    # Gmail revoke outbox (defaults only; do not put secrets here)
    gmail_revoke_outbox_ttl_hours: int = 48
    gmail_revoke_max_attempts: int = 5
    gmail_revoke_timeout_seconds: int = 8
    gmail_revoke_lock_lease_minutes: int = 15
    # Retention TTLs are adopted in retention.py; kill switch defaults ON so
    # apply mode cannot delete until ops explicitly sets RETENTION_KILL_SWITCH=false.
    retention_kill_switch: bool = True
    retention_dry_run_default: bool = True
    # In-process HTTP rate limits (Phase 6). OTP also has DB-backed IP counters.
    rate_limit_enabled: bool = True
    rate_limit_window_seconds: int = 60
    rate_limit_max: int = 120
    rate_limit_auth_window_seconds: int = 60
    rate_limit_auth_max: int = 30

    @model_validator(mode="after")
    def _apply_local_model_aliases(self) -> "Settings":
        if not self.qwen_base_url.strip() and self.ollama_base_url.strip():
            self.qwen_base_url = self.ollama_base_url.strip()
        if not self.qwen_model_name.strip() and self.ollama_model.strip():
            self.qwen_model_name = self.ollama_model.strip()
        return self

    def cors_origin_list(self) -> list[str]:
        raw = self.cors_origins.strip()
        if raw == "*":
            return ["*"]
        return [item.strip() for item in raw.split(",") if item.strip()]

    def safe_browsing_key(self) -> str:
        return (self.google_safe_browsing_api_key or self.safe_browsing_api_key or "").strip()

    def gmail_oauth_configured(self) -> bool:
        return bool(
            self.google_client_id.strip()
            and self.google_client_secret.strip()
            and self.google_redirect_uri.strip()
            and self.gmail_token_key.strip()
        )

    def gmail_token_key_valid(self) -> bool:
        raw = (self.gmail_token_key or "").strip()
        if not raw:
            return False
        try:
            key = base64.urlsafe_b64decode(raw + "=" * (-len(raw) % 4))
        except Exception:
            return False
        return len(key) == 32

    def integration_status(self) -> dict[str, str]:
        """Return configured|unavailable for optional providers. Never includes secret values."""
        gmail = "unavailable"
        if self.gmail_oauth_configured():
            gmail = "configured" if self.gmail_token_key_valid() else "misconfigured"

        return {
            "virustotal": "configured" if self.virustotal_api_key.strip() else "unavailable",
            "safe_browsing": "configured" if self.safe_browsing_key() else "unavailable",
            "whois": "configured" if self.whois_api_key.strip() else "unavailable",
            "qwen": "configured" if self.qwen_base_url.strip() and self.qwen_model_name.strip() else "unavailable",
            "gnews": "configured" if self.gnews_api_key.strip() else "unavailable",
            "nvd": "configured" if self.nvd_api_key.strip() else "unavailable",
            "gmail": gmail,
            "whatsapp_meta": "configured"
            if self.whatsapp_token.strip() and self.whatsapp_phone_number_id.strip()
            else "unavailable",
            "gowa": "configured"
            if self.gowa_base_url.strip() and self.gowa_username.strip() and self.gowa_password.strip()
            else "unavailable",
        }

    def log_integration_status(self) -> None:
        status = self.integration_status()
        available = sorted(name for name, state in status.items() if state == "configured")
        missing = sorted(name for name, state in status.items() if state == "unavailable")
        bad = sorted(name for name, state in status.items() if state == "misconfigured")
        logger.info(
            "optional_integrations configured=%s unavailable=%s misconfigured=%s",
            ",".join(available) or "-",
            ",".join(missing) or "-",
            ",".join(bad) or "-",
        )

    def assert_safe(self) -> None:
        if os.environ.get("FERNET_KEY", "").strip():
            raise RuntimeError(
                "FERNET_KEY is not supported. Use GMAIL_TOKEN_KEY (url-safe base64 of 32 bytes) "
                "for AES-GCM token encryption, and remove FERNET_KEY from the environment."
            )

        if self.auto_create_tables and not self.debug:
            raise RuntimeError(
                "AUTO_CREATE_TABLES cannot be enabled when DEBUG=false. "
                "Apply schema changes with Alembic using DATABASE_URL."
            )
        if self.debug:
            return

        if not (self.app_database_url or "").strip():
            raise RuntimeError(
                "Set APP_DATABASE_URL to the limited cybersense_app role when DEBUG=false. "
                "DATABASE_URL is for Alembic only and is not used as a runtime fallback."
            )
        if self.jwt_secret.startswith("dev-only") or self.otp_pepper.startswith("dev-only"):
            raise RuntimeError("Set JWT_SECRET and OTP_PEPPER before running with DEBUG=false")
        if len(self.jwt_secret.strip()) < 32 or len(self.otp_pepper.strip()) < 32:
            raise RuntimeError("JWT_SECRET and OTP_PEPPER must each be at least 32 characters when DEBUG=false")
        if self.expose_dev_otp:
            raise RuntimeError("Set EXPOSE_DEV_OTP=false when DEBUG=false")
        origins = self.cors_origin_list()
        if not origins or origins == ["*"] or any(item == "*" for item in origins):
            raise RuntimeError(
                "Set CORS_ORIGINS to an explicit allow-list when DEBUG=false. Wildcard origins are not allowed."
            )
        if self.otp_provider == "gowa" and (
            not self.gowa_base_url or not self.gowa_username or not self.gowa_password
        ):
            raise RuntimeError("Set GOWA_BASE_URL, GOWA_USERNAME, and GOWA_PASSWORD before running with DEBUG=false")
        if self.otp_provider == "whatsapp" and (
            not self.whatsapp_token.strip() or not self.whatsapp_phone_number_id.strip()
        ):
            raise RuntimeError(
                "Set WHATSAPP_TOKEN and WHATSAPP_PHONE_NUMBER_ID before running with DEBUG=false "
                "when OTP_PROVIDER=whatsapp"
            )

        gmail_bits = [
            self.google_client_id.strip(),
            self.google_client_secret.strip(),
            self.gmail_token_key.strip(),
        ]
        if any(gmail_bits) and not all(gmail_bits):
            raise RuntimeError(
                "Gmail OAuth is partially configured. Set GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, "
                "GOOGLE_REDIRECT_URI, and GMAIL_TOKEN_KEY together, or leave all empty."
            )
        if self.gmail_token_key.strip() and not self.gmail_token_key_valid():
            raise RuntimeError(
                "GMAIL_TOKEN_KEY must be url-safe base64 encoding of exactly 32 raw bytes (AES-GCM)."
            )

    def __repr__(self) -> str:
        parts: list[str] = []
        for name in type(self).model_fields:
            value: Any = getattr(self, name)
            if name in _SECRET_FIELD_NAMES:
                parts.append(f"{name}={'set' if str(value or '').strip() else 'empty'}")
            else:
                parts.append(f"{name}={value!r}")
        return f"Settings({', '.join(parts)})"


settings = Settings()
