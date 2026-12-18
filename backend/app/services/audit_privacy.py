"""Audit metadata allow-list and helpers that keep PII out of new audit rows."""

from __future__ import annotations

from typing import Any, Optional
from uuid import UUID

ALLOWED_METADATA_KEYS = frozenset({
    "purpose",
    "version",
    "error_category",
    "counts",
    "scans",
    "source",
    "result",
    "fields",
    "verified",
})


def sanitize_audit_metadata(metadata: Optional[dict]) -> dict:
    if not metadata:
        return {}
    clean: dict[str, Any] = {}
    for key, value in metadata.items():
        if key not in ALLOWED_METADATA_KEYS:
            continue
        if isinstance(value, (str, int, float, bool)) or value is None:
            clean[key] = value
        elif isinstance(value, dict) and key == "counts":
            clean[key] = {str(k): int(v) for k, v in value.items() if isinstance(v, (int, float))}
    return clean


def otp_audit_target(challenge_id: Optional[UUID]) -> str:
    """Non-PII target for OTP audit rows. Never a phone number."""
    if challenge_id is None:
        return ""
    return str(challenge_id)
