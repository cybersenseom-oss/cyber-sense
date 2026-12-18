from __future__ import annotations

import logging
import time
from urllib.parse import urlencode, urlparse

import httpx

logger = logging.getLogger(__name__)

_CACHE: dict[str, tuple[float, bytes, str]] = {}
_ALLOWED = {
    "www.bleepingcomputer.com",
    "feeds.feedburner.com",
    "krebsonsecurity.com",
    "www.securityweek.com",
    "www.cisa.gov",
    "techcrunch.com",
    "www.theverge.com",
    "feeds.arstechnica.com",
    "www.technologyreview.com",
    "aitnews.com",
    "gnews.io",
    "hacker-news.firebaseio.com",
    "services.nvd.nist.gov",
    "api.first.org",
}


class FetchError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def allowed(url: str) -> bool:
    parsed = urlparse(url)
    host = (parsed.hostname or "").lower()
    return parsed.scheme == "https" and host in _ALLOWED and not parsed.username and not parsed.password


def fetch(url: str, *, headers: dict | None = None, params: dict | None = None, timeout: float = 12, limit: int = 8_000_000, cache_seconds: int = 600) -> tuple[bytes, str]:
    if not allowed(url):
        raise FetchError("blocked_url")
    visible = {name: value for name, value in (params or {}).items() if name.lower() not in {"apikey", "key", "api_key"}}
    key = url + ("?" + urlencode(sorted(visible.items())) if visible else "")
    cached = _CACHE.get(key)
    now = time.monotonic()
    if cached and cached[0] > now:
        return cached[1], cached[2]
    request_headers = {"User-Agent": "CyberSense/1.0 (university news check)", "Accept": "application/json, application/xml, text/xml, */*"}
    if headers:
        request_headers.update(headers)
    delay = 1.0
    last = "unreachable"
    for attempt in range(3):
        try:
            response = httpx.get(url, params=params, headers=request_headers, timeout=timeout, follow_redirects=False)
        except httpx.HTTPError:
            last = "unreachable"
        else:
            if response.status_code in {301, 302, 303, 307, 308}:
                location = response.headers.get("location") or ""
                if not allowed(location):
                    raise FetchError("blocked_redirect")
                url = location
                key = url
                continue
            if response.status_code in {429, 502, 503}:
                last = f"http_{response.status_code}"
            elif response.status_code >= 300:
                raise FetchError(f"http_{response.status_code}")
            else:
                body = response.content[: limit + 1]
                if len(body) > limit:
                    raise FetchError("too_large")
                content_type = response.headers.get("content-type", "")
                _CACHE[key] = (time.monotonic() + cache_seconds, body, content_type)
                return body, content_type
        if attempt < 2:
            time.sleep(delay)
            delay *= 2
    logger.info("intel fetch failed reason=%s", last)
    raise FetchError(last)
