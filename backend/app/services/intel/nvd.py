from __future__ import annotations

import json
from datetime import datetime, timezone

from app.core.config import settings
from app.services.intel.http import FetchError, fetch
from app.services.intel.textutil import cvss_severity, plain_text, valid_cve


class NvdError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def latest(page_size: int = 20) -> list[dict]:
    headers = {}
    if settings.nvd_api_key:
        headers["apiKey"] = settings.nvd_api_key
    try:
        body, _content_type = fetch(settings.nvd_api_url, headers=headers, params={"resultsPerPage": str(page_size)}, cache_seconds=1800)
        payload = json.loads(body.decode("utf-8"))
    except FetchError as exc:
        raise NvdError(exc.reason) from None
    except (UnicodeError, json.JSONDecodeError) as exc:
        raise NvdError("invalid_json") from exc
    if not isinstance(payload, dict):
        raise NvdError("invalid_json")
    records = []
    for item in payload.get("vulnerabilities") or []:
        parsed = parse_cve(item if isinstance(item, dict) else {})
        if parsed is not None:
            records.append(parsed)
    return records


def parse_cve(item: dict) -> dict | None:
    cve = item.get("cve") if isinstance(item.get("cve"), dict) else item
    if not isinstance(cve, dict):
        return None
    cve_id = valid_cve(str(cve.get("id") or ""))
    if cve_id is None:
        return None
    description = ""
    for entry in cve.get("descriptions") or []:
        if isinstance(entry, dict) and entry.get("lang") == "en":
            description = plain_text(str(entry.get("value") or ""), 2000)
            break
    score, reported = _cvss(cve.get("metrics") if isinstance(cve.get("metrics"), dict) else {})
    return {
        "cve_id": cve_id,
        "description": description,
        "cvss_score": score,
        "cvss_severity": cvss_severity(score, reported),
        "published_at": _when(str(cve.get("published") or "")),
        "last_modified": _when(str(cve.get("lastModified") or "")),
    }


def _cvss(metrics: dict) -> tuple[float | None, str]:
    for key in ("cvssMetricV31", "cvssMetricV30", "cvssMetricV40", "cvssMetricV2"):
        rows = metrics.get(key) or []
        if not rows or not isinstance(rows[0], dict):
            continue
        data = rows[0].get("cvssData") if isinstance(rows[0].get("cvssData"), dict) else {}
        raw = data.get("baseScore")
        reported = str(data.get("baseSeverity") or rows[0].get("baseSeverity") or "")
        if isinstance(raw, (int, float)) and not isinstance(raw, bool):
            return float(raw), reported
    return None, ""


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
