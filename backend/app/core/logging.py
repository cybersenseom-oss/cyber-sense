"""Structured logging helpers. Never log passwords, OTPs, JWTs, or API keys."""

from __future__ import annotations

import json
import logging
import sys
from datetime import datetime, timezone
from typing import Any

from app.core.request_context import get_request_id

_SECRET_HINTS = (
    "password",
    "otp",
    "token",
    "secret",
    "authorization",
    "api_key",
    "apikey",
    "pepper",
    "refresh",
    "access_token",
    "jwt",
    "bearer",
    "ciphertext",
    "email_body",
    "gmail_token",
)

_SECURITY_LOGGER = logging.getLogger("cybersense.security")


def log_security_event(category: str, message: str, **context: Any) -> None:
    """Structured security event for SIEM/stdout. Never pass secrets in context."""
    extras = {"error_category": category}
    for key, value in context.items():
        if value is None:
            continue
        extras[key] = value
    _SECURITY_LOGGER.warning(message, extra=extras)


class StructuredFormatter(logging.Formatter):
    def format(self, record: logging.LogRecord) -> str:
        payload: dict[str, Any] = {
            "ts": datetime.now(timezone.utc).isoformat(),
            "level": record.levelname,
            "logger": record.name,
            "message": record.getMessage(),
            "request_id": get_request_id() or None,
        }
        if record.exc_info:
            payload["exc_info"] = self.formatException(record.exc_info)
        # Drop accidental secret-looking extra keys instead of printing them.
        for key, value in record.__dict__.items():
            if key in logging.LogRecord.__dict__ or key in {
                "name",
                "msg",
                "args",
                "levelname",
                "levelno",
                "pathname",
                "filename",
                "module",
                "exc_info",
                "exc_text",
                "stack_info",
                "lineno",
                "funcName",
                "created",
                "msecs",
                "relativeCreated",
                "thread",
                "threadName",
                "processName",
                "process",
                "message",
            }:
                continue
            lowered = key.lower()
            if any(hint in lowered for hint in _SECRET_HINTS):
                payload[key] = "[redacted]"
            else:
                payload[key] = value
        return json.dumps(payload, default=str, ensure_ascii=False)


def configure_logging(*, debug: bool) -> None:
    root = logging.getLogger()
    if getattr(root, "_cybersense_configured", False):
        return
    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(StructuredFormatter())
    root.handlers.clear()
    root.addHandler(handler)
    root.setLevel(logging.DEBUG if debug else logging.INFO)
    logging.getLogger("uvicorn.access").setLevel(logging.INFO)
    logging.getLogger("sqlalchemy.engine").setLevel(logging.WARNING)
    root._cybersense_configured = True  # type: ignore[attr-defined]
