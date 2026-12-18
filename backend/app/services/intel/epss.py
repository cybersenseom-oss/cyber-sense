from __future__ import annotations

import json

from app.core.config import settings
from app.services.intel.http import FetchError, fetch
from app.services.intel.textutil import valid_cve


class EpssError(Exception):
    def __init__(self, reason: str) -> None:
        self.reason = reason
        super().__init__(reason)


def scores(cve_ids: list[str]) -> dict[str, dict]:
    cleaned = []
    for item in cve_ids:
        cve_id = valid_cve(item)
        if cve_id is not None:
            cleaned.append(cve_id)
    if not cleaned:
        return {}
    found = {}
    for start in range(0, len(cleaned), 50):
        batch = cleaned[start : start + 50]
        found.update(_batch(batch))
    return found


def _batch(cve_ids: list[str]) -> dict[str, dict]:
    try:
        body, _content_type = fetch(settings.epss_api_url, params={"cve": ",".join(cve_ids)}, cache_seconds=12 * 3600)
        payload = json.loads(body.decode("utf-8"))
    except FetchError as exc:
        raise EpssError(exc.reason) from None
    except (UnicodeError, json.JSONDecodeError) as exc:
        raise EpssError("invalid_json") from exc
    return parse_scores(payload if isinstance(payload, dict) else {})


def parse_scores(payload: dict) -> dict[str, dict]:
    found = {}
    for item in payload.get("data") or []:
        if not isinstance(item, dict):
            continue
        cve_id = valid_cve(str(item.get("cve") or ""))
        if cve_id is None:
            continue
        try:
            score = float(item.get("epss"))
            percentile = float(item.get("percentile"))
        except (TypeError, ValueError):
            continue
        if not 0 <= score <= 1 or not 0 <= percentile <= 1:
            continue
        found[cve_id] = {"epss_score": score, "epss_percentile": percentile}
    return found
