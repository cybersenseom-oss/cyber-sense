from __future__ import annotations

import json
from datetime import datetime, timezone

from app.core.config import settings
from app.services.intel.http import FetchError, fetch
from app.services.intel.textutil import plain_text, valid_cve


class KevError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def catalog() -> list[dict]:
    try:
        body, _content_type = fetch(settings.cisa_kev_url, cache_seconds=6 * 3600, limit=12_000_000)
        payload = json.loads(body.decode("utf-8"))
    except FetchError as exc:
        raise KevError(exc.reason) from None
    except (UnicodeError, json.JSONDecodeError) as exc:
        raise KevError("invalid_json") from exc
    return parse_catalog(payload if isinstance(payload, dict) else {})


def parse_catalog(payload: dict) -> list[dict]:
    rows = []
    for item in payload.get("vulnerabilities") or []:
        if not isinstance(item, dict):
            continue
        cve_id = valid_cve(str(item.get("cveID") or ""))
        if cve_id is None:
            continue
        rows.append(
            {
                "cve_id": cve_id,
                "description": plain_text(str(item.get("shortDescription") or item.get("vulnerabilityName") or ""), 2000),
                "vendor": plain_text(str(item.get("vendorProject") or ""), 200),
                "product": plain_text(str(item.get("product") or ""), 200),
                "name": plain_text(str(item.get("vulnerabilityName") or ""), 300),
                "ransomware_use": plain_text(str(item.get("knownRansomwareCampaignUse") or ""), 40),
                "published_at": _day(str(item.get("dateAdded") or "")),
            }
        )
    return rows


def _day(value: str) -> datetime | None:
    if not value:
        return None
    try:
        parsed = datetime.strptime(value[:10], "%Y-%m-%d")
    except ValueError:
        return None
    return parsed.replace(tzinfo=timezone.utc)
