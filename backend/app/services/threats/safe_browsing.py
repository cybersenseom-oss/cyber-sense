import time
from typing import Optional

import httpx

from app.core.config import settings
from app.services.threats.httputil import request_with_retry
from app.services.threats.result import ProviderHit
from app.services.threats.targets import Target

_KNOWN = {"MALWARE", "SOCIAL_ENGINEERING", "UNWANTED_SOFTWARE", "POTENTIALLY_HARMFUL_APPLICATION"}
_THREAT_NUMBERS = {1: "MALWARE", 2: "SOCIAL_ENGINEERING", 3: "UNWANTED_SOFTWARE", 4: "POTENTIALLY_HARMFUL_APPLICATION"}
_CACHE: dict[str, tuple[float, ProviderHit]] = {}


class GoogleSafeBrowsingService:
    def __init__(self, client: Optional[httpx.Client] = None) -> None:
        self._client = client

    def lookup(self, target: Target) -> ProviderHit:
        key = settings.safe_browsing_key()
        if not key:
            return ProviderHit("safe_browsing", "unavailable")
        cached = _CACHE.get(target.url)
        if cached and time.monotonic() < cached[0]:
            return cached[1]
        url = f"{settings.google_safe_browsing_api_url.rstrip('/')}/urls:search"
        # Sends the URL only — never an email body.
        response = request_with_retry(
            "GET",
            url,
            params={"key": key, "urls": target.url},
            timeout=8,
            client=self._client,
            retry_transient=True,
        )
        if response is None:
            return ProviderHit("safe_browsing", "error", {"reason": "unreachable"})
        if response.status_code == 429:
            return ProviderHit("safe_browsing", "error", {"reason": "quota"})
        if response.status_code >= 300:
            return ProviderHit("safe_browsing", "error", {"reason": f"http_{response.status_code}"})
        body = _body(response)
        threats = []
        for item in body.get("threats") or []:
            if not isinstance(item, dict):
                continue
            for name in item.get("threatTypes") or item.get("threat_types") or []:
                if name in _KNOWN:
                    threats.append(name)
        unique = list(dict.fromkeys(threats))
        status = "malicious" if unique else "no_detection"
        result = ProviderHit("safe_browsing", status, {"threats": unique, "matched": "yes" if unique else "no"})
        seconds = _cache_seconds(body.get("cacheDuration") or body.get("cache_duration"))
        _CACHE[target.url] = (time.monotonic() + seconds, result)
        return result


def _body(response: httpx.Response) -> dict:
    if not response.content:
        return {}
    content_type = response.headers.get("content-type", "")
    if "json" in content_type or response.content[:1] in {b"{", b"["}:
        return response.json()
    return _protobuf(response.content)


def _protobuf(content: bytes) -> dict:
    threats = []
    cache = "300s"
    for field, value in _fields(content):
        if field == 1 and isinstance(value, (bytes, bytearray)):
            url = ""
            names = []
            for inner, inner_value in _fields(value):
                if inner == 1 and isinstance(inner_value, (bytes, bytearray)):
                    url = inner_value.decode("utf-8", "replace")
                elif inner == 2 and isinstance(inner_value, int):
                    names.append(_THREAT_NUMBERS.get(inner_value, "OTHER"))
                elif inner == 2 and isinstance(inner_value, (bytes, bytearray)):
                    names.extend(_THREAT_NUMBERS.get(item, "OTHER") for item in _packed(inner_value))
            if names:
                threats.append({"url": url, "threatTypes": names})
        elif field == 2 and isinstance(value, (bytes, bytearray)):
            for inner, inner_value in _fields(value):
                if inner == 1 and isinstance(inner_value, int):
                    cache = f"{inner_value}s"
    return {"threats": threats, "cacheDuration": cache}


def _fields(data: bytes):
    index = 0
    while index < len(data):
        key, index = _varint(data, index)
        field, wire = key >> 3, key & 7
        if wire == 0:
            value, index = _varint(data, index)
            yield field, value
        elif wire == 2:
            length, index = _varint(data, index)
            yield field, data[index:index + length]
            index += length
        elif wire == 5:
            index += 4
        elif wire == 1:
            index += 8
        else:
            return


def _varint(data: bytes, index: int) -> tuple[int, int]:
    result = 0
    shift = 0
    while index < len(data):
        byte = data[index]
        index += 1
        result |= (byte & 0x7F) << shift
        if not byte & 0x80:
            return result, index
        shift += 7
    return result, index


def _packed(data: bytes) -> list[int]:
    values = []
    index = 0
    while index < len(data):
        value, index = _varint(data, index)
        values.append(value)
    return values


def _cache_seconds(value) -> float:
    if isinstance(value, str) and value.endswith("s"):
        try:
            parsed = float(value[:-1])
        except ValueError:
            parsed = 300
    else:
        parsed = 300
    return min(max(parsed, 60), 24 * 60 * 60)
