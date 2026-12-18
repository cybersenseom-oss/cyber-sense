"""Authenticated encryption for Gmail tokens. The key never lives in the database."""

from __future__ import annotations

import base64
import os
from typing import Optional

from cryptography.hazmat.primitives.ciphers.aead import AESGCM

from app.core.config import settings
from app.core.errors import AppError


def _key() -> bytes:
    raw = (settings.gmail_token_key or "").strip()
    if not raw:
        raise AppError("GMAIL_NOT_CONFIGURED", "Gmail token protection is not configured", 503)
    try:
        key = base64.urlsafe_b64decode(raw + "=" * (-len(raw) % 4))
    except Exception as exc:
        raise AppError("GMAIL_NOT_CONFIGURED", "Gmail token protection is not configured", 503) from exc
    if len(key) != 32:
        raise AppError("GMAIL_NOT_CONFIGURED", "Gmail token protection is not configured", 503)
    return key


def _aad_bytes(associated_data: Optional[str]) -> Optional[bytes]:
    if associated_data is None:
        return None
    return associated_data.encode()


def encrypt_text(value: str, *, associated_data: Optional[str] = None) -> str:
    nonce = os.urandom(12)
    sealed = AESGCM(_key()).encrypt(nonce, value.encode(), _aad_bytes(associated_data))
    return base64.urlsafe_b64encode(nonce + sealed).decode()


def decrypt_text(blob: str, *, associated_data: Optional[str] = None) -> str:
    try:
        packed = base64.urlsafe_b64decode(blob + "=" * (-len(blob) % 4))
        return AESGCM(_key()).decrypt(packed[:12], packed[12:], _aad_bytes(associated_data)).decode()
    except AppError:
        raise
    except Exception as exc:
        raise AppError("GMAIL_TOKEN", "The saved Gmail connection could not be read", 409) from exc


def revoke_aad(*, outbox_id, user_id) -> str:
    return f"revoke|{outbox_id}|{user_id}"
