"""Gmail API reads. Tokens stay in the Authorization header and are not logged."""

from __future__ import annotations

import httpx

from app.core.errors import AppError

_BASE = "https://gmail.googleapis.com/gmail/v1/users/me"


def profile(access_token: str) -> dict:
    return _get(f"{_BASE}/profile", access_token)


def list_messages(access_token: str, *, page_token: str, query: str, limit: int) -> dict:
    params = {"maxResults": str(limit)}
    if page_token:
        params["pageToken"] = page_token[:200]
    if query:
        params["q"] = query[:200]
    return _get(f"{_BASE}/messages", access_token, params)


def message(access_token: str, message_id: str, *, full: bool) -> dict:
    if full:
        return _get(f"{_BASE}/messages/{message_id}", access_token, {"format": "full"})
    return _get(f"{_BASE}/messages/{message_id}", access_token, {"format": "metadata", "metadataHeaders": ["From", "To", "Subject", "Date"]})


def _get(url: str, access_token: str, params=None) -> dict:
    try:
        response = httpx.get(url, params=params, headers={"Authorization": f"Bearer {access_token}", "Accept": "application/json"}, timeout=12, follow_redirects=False)
    except httpx.HTTPError as exc:
        raise AppError("GMAIL_UNAVAILABLE", "Gmail could not be reached", 502) from exc
    if response.status_code in {401, 403}:
        raise AppError("GMAIL_REVOKED", "Gmail permission is no longer valid. Connect again.", 409)
    if response.status_code >= 300:
        raise AppError("GMAIL_UNAVAILABLE", "Gmail could not be reached", 502)
    try:
        return response.json()
    except ValueError as exc:
        raise AppError("GMAIL_UNAVAILABLE", "Gmail could not be reached", 502) from exc
