"""Google OAuth 2.0 authorization-code flow for read-only Gmail access."""

from __future__ import annotations

import base64
import hashlib
import secrets
from typing import Optional
from urllib.parse import urlencode

import httpx

from app.core.config import settings
from app.core.errors import AppError

READONLY_SCOPE = "https://www.googleapis.com/auth/gmail.readonly"
AUTH_URL = "https://accounts.google.com/o/oauth2/v2/auth"
TOKEN_URL = "https://oauth2.googleapis.com/token"
REVOKE_URL = "https://oauth2.googleapis.com/revoke"
_FORBIDDEN = ("gmail.send", "gmail.modify", "gmail.compose", "gmail.insert", "gmail.labels", "gmail.settings", "mail.google.com")


def configured() -> bool:
    return settings.gmail_oauth_configured() and settings.gmail_token_key_valid()


def require_config() -> None:
    if not configured():
        raise AppError("GMAIL_NOT_CONFIGURED", "Gmail authorization is not configured", 503)
    if settings.google_oauth_scopes.strip() != READONLY_SCOPE:
        raise AppError("GMAIL_SCOPE", "Only read-only Gmail access is allowed", 500)
    if not settings.google_redirect_uri.startswith("http://127.0.0.1") and not settings.google_redirect_uri.startswith("http://localhost") and not settings.google_redirect_uri.startswith("https://"):
        raise AppError("GMAIL_NOT_CONFIGURED", "Gmail authorization is not configured", 503)


def new_state() -> str:
    return secrets.token_urlsafe(32)


def new_verifier() -> str:
    return secrets.token_urlsafe(64)


def challenge_for(verifier: str) -> str:
    digest = hashlib.sha256(verifier.encode()).digest()
    return base64.urlsafe_b64encode(digest).rstrip(b"=").decode()


def state_hash(state: str) -> str:
    return hashlib.sha256(state.encode()).hexdigest()


def authorization_url(state: str, verifier: str, *, prompt_consent: bool) -> str:
    require_config()
    params = {
        "client_id": settings.google_client_id,
        "redirect_uri": settings.google_redirect_uri,
        "response_type": "code",
        "scope": READONLY_SCOPE,
        "state": state,
        "code_challenge": challenge_for(verifier),
        "code_challenge_method": "S256",
        "access_type": "offline",
        "include_granted_scopes": "true",
    }
    if prompt_consent:
        params["prompt"] = "consent"
    return AUTH_URL + "?" + urlencode(params)


def _reject_scope(scope: str) -> None:
    folded = scope.lower()
    if any(name in folded for name in _FORBIDDEN):
        raise AppError("GMAIL_SCOPE", "Only read-only Gmail access is allowed", 403)


def exchange_code(code: str, verifier: str) -> dict:
    require_config()
    payload = _token({
        "code": code,
        "code_verifier": verifier,
        "grant_type": "authorization_code",
        "redirect_uri": settings.google_redirect_uri,
    })
    _reject_scope(str(payload.get("scope") or READONLY_SCOPE))
    return payload


def refresh_access(refresh_token: str) -> dict:
    require_config()
    payload = _token({"grant_type": "refresh_token", "refresh_token": refresh_token})
    _reject_scope(str(payload.get("scope") or READONLY_SCOPE))
    return payload


def revoke_token(token: str, *, timeout: float | None = None) -> str:
    """Revoke a Google OAuth token. Returns a category string only — never the token.

    Categories: empty | success | already_revoked | rejected | timeout | network_error | unavailable
    """
    if not token:
        return "empty"
    seconds = timeout if timeout is not None else 8.0
    try:
        response = httpx.post(REVOKE_URL, data={"token": token}, timeout=seconds, follow_redirects=False)
    except httpx.TimeoutException:
        return "timeout"
    except httpx.HTTPError:
        return "network_error"
    # Google returns 200 on success. 400 invalid_token means already gone.
    if response.status_code == 200:
        return "success"
    if response.status_code == 400:
        reason = _error_code(response)
        if reason in {"invalid_token", "invalid_grant"}:
            return "already_revoked"
        return "rejected"
    return "unavailable"


def _token(form: dict) -> dict:
    form["client_id"] = settings.google_client_id
    form["client_secret"] = settings.google_client_secret
    try:
        response = httpx.post(TOKEN_URL, data=form, timeout=12, follow_redirects=False)
    except httpx.HTTPError as exc:
        raise AppError("GMAIL_UNAVAILABLE", "Google authorization could not be completed", 502) from exc
    if response.status_code >= 300:
        reason = _error_code(response)
        if reason in {"invalid_grant", "invalid_token"}:
            raise AppError("GMAIL_REVOKED", "Gmail permission is no longer valid. Connect again.", 409)
        raise AppError("GMAIL_UNAVAILABLE", "Google authorization could not be completed", 502)
    try:
        payload = response.json()
    except ValueError as exc:
        raise AppError("GMAIL_UNAVAILABLE", "Google authorization could not be completed", 502) from exc
    if not payload.get("access_token"):
        raise AppError("GMAIL_UNAVAILABLE", "Google authorization could not be completed", 502)
    return payload


def _error_code(response: httpx.Response) -> str:
    try:
        body = response.json()
    except ValueError:
        return ""
    return str(body.get("error") or "")


def expires_in(payload: dict) -> Optional[int]:
    try:
        return int(payload.get("expires_in") or 0)
    except (TypeError, ValueError):
        return None
