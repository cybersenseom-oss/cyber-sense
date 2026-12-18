from __future__ import annotations

import json

from app.services.intel.http import FetchError, fetch
from app.services.intel.textutil import plain_text


class HackerNewsError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def stories(kind: str = "top", limit: int = 30) -> list[dict]:
    name = "newstories" if kind == "new" else "topstories"
    try:
        body, _content_type = fetch(f"https://hacker-news.firebaseio.com/v0/{name}.json", cache_seconds=900)
        identifiers = json.loads(body.decode("utf-8"))
    except (FetchError, UnicodeError, json.JSONDecodeError) as exc:
        reason = exc.reason if isinstance(exc, FetchError) else "invalid_json"
        raise HackerNewsError(reason) from None
    if not isinstance(identifiers, list):
        raise HackerNewsError("invalid_json")
    found = []
    for identifier in identifiers[:limit]:
        item = _item(identifier)
        if item is not None:
            found.append(item)
    return found


def _item(identifier) -> dict | None:
    try:
        body, _content_type = fetch(f"https://hacker-news.firebaseio.com/v0/item/{int(identifier)}.json", cache_seconds=900)
        payload = json.loads(body.decode("utf-8"))
    except (FetchError, UnicodeError, json.JSONDecodeError, TypeError, ValueError):
        return None
    if not isinstance(payload, dict) or payload.get("type") != "story":
        return None
    title = plain_text(str(payload.get("title") or ""), 300)
    url = str(payload.get("url") or "")
    if not title or not url.startswith("http"):
        return None
    published = None
    if isinstance(payload.get("time"), int):
        from datetime import datetime, timezone

        published = datetime.fromtimestamp(payload["time"], timezone.utc)
    return {
        "title": title,
        "description": "",
        "url": url,
        "image_url": "",
        "published_at": published,
        "source_name": "Hacker News",
        "source_url": "https://news.ycombinator.com",
    }
