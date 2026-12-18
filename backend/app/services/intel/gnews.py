from __future__ import annotations

import json
from datetime import datetime, timezone

from app.core.config import settings
from app.services.intel.http import FetchError, fetch
from app.services.intel.textutil import plain_text


class GNewsError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def configured() -> bool:
    return bool(settings.gnews_api_key)


def search(query: str, language: str) -> list[dict]:
    if not configured():
        raise GNewsError("unconfigured")
    lang = "ar" if language == "ar" else "en"
    try:
        body, _content_type = fetch(
            settings.gnews_api_url,
            params={"q": query, "lang": lang, "max": "10", "apikey": settings.gnews_api_key},
            cache_seconds=3600,
        )
    except FetchError as exc:
        raise GNewsError(exc.reason) from None
    try:
        payload = json.loads(body.decode("utf-8"))
    except (UnicodeError, json.JSONDecodeError) as exc:
        raise GNewsError("invalid_json") from exc
    if not isinstance(payload, dict):
        raise GNewsError("invalid_json")
    if payload.get("errors"):
        raise GNewsError("quota" if "limit" in str(payload.get("errors")).lower() else "rejected")
    articles = []
    for item in payload.get("articles") or []:
        if not isinstance(item, dict):
            continue
        title = plain_text(str(item.get("title") or ""), 300)
        url = str(item.get("url") or "")
        if not title or not url.startswith("http"):
            continue
        source = item.get("source") if isinstance(item.get("source"), dict) else {}
        articles.append(
            {
                "title": title,
                "description": plain_text(str(item.get("description") or ""), 1200),
                "url": url,
                "image_url": str(item.get("image") or ""),
                "published_at": _when(str(item.get("publishedAt") or "")),
                "source_name": plain_text(str(source.get("name") or "GNews"), 80) or "GNews",
                "source_url": str(source.get("url") or "https://gnews.io"),
                "language": lang,
            }
        )
    return articles


def _when(value: str) -> datetime | None:
    if not value:
        return None
    try:
        parsed = datetime.fromisoformat(value.replace("Z", "+00:00"))
    except ValueError:
        return None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed
