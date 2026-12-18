import base64
import time
from typing import Optional

import httpx

from app.core.config import settings
from app.services.threats.httputil import request_with_retry
from app.services.threats.result import ProviderHit
from app.services.threats.targets import Target

_CACHE: dict[str, tuple[float, ProviderHit]] = {}
_CACHE_SECONDS = 900


class VirusTotalService:
    def __init__(self, client: Optional[httpx.Client] = None) -> None:
        self._client = client

    def lookup(self, target: Target) -> ProviderHit:
        if not settings.virustotal_api_key:
            return ProviderHit("virustotal", "unavailable")
        cached = _CACHE.get(target.url)
        if cached and time.monotonic() - cached[0] < _CACHE_SECONDS:
            return cached[1]
        hits = [self._get("urls", _url_id(target.url))]
        if hits[0].status == "error" and hits[0].detail.get("reason") == "quota":
            return hits[0]
        if target.ip:
            hits.append(self._get("ip_addresses", target.ip))
        else:
            for name in _domain_names(target.domain or target.host):
                hit = self._get("domains", name)
                hits.append(hit)
                if hit.status == "error" and hit.detail.get("reason") == "quota":
                    break
        finished = [item for item in hits if _finished(item)]
        if finished:
            return self._remember(target.url, _merge(finished))
        if hits[0].status == "missing":
            submitted = self._submit_and_wait(_url_id(target.url))
            if _finished(submitted):
                return self._remember(target.url, submitted)
            hits.append(submitted)
        result = _merge(hits)
        if _finished(result):
            return self._remember(target.url, result)
        return result

    def _get(self, kind: str, identifier: str) -> ProviderHit:
        response = self._request("GET", f"/{kind}/{identifier}")
        if response is None:
            return ProviderHit("virustotal", "error", {"reason": "unreachable"})
        if response.status_code == 429:
            return ProviderHit("virustotal", "error", {"reason": "quota"})
        if response.status_code == 404:
            return ProviderHit("virustotal", "missing", {"source": kind, "reason": "not_found"})
        if response.status_code >= 300:
            return ProviderHit("virustotal", "error", {"reason": f"http_{response.status_code}"})
        return _from_attributes(response.json(), kind)

    def _submit_and_wait(self, url_identifier: str) -> ProviderHit:
        submitted = self._request("POST", "/urls", data={"url": _url_from_id(url_identifier)})
        if submitted is None:
            return ProviderHit("virustotal", "error", {"reason": "unreachable"})
        if submitted.status_code == 429:
            return ProviderHit("virustotal", "error", {"reason": "quota"})
        if submitted.status_code >= 300:
            return ProviderHit("virustotal", "error", {"reason": f"http_{submitted.status_code}"})
        analysis = (submitted.json().get("data") or {}).get("id")
        if not analysis:
            return ProviderHit("virustotal", "pending", {"source": "analysis"})
        for attempt in range(3):
            report = self._request("GET", f"/analyses/{analysis}")
            if report is None or report.status_code >= 300:
                return ProviderHit("virustotal", "pending", {"source": "analysis"})
            attributes = (report.json().get("data") or {}).get("attributes") or {}
            if attributes.get("status") == "completed":
                return _from_attributes({"data": {"attributes": attributes}}, "urls")
            if attempt < 2 and self._client is None:
                time.sleep(2)
        return ProviderHit("virustotal", "pending", {"source": "analysis"})

    def _remember(self, url: str, result: ProviderHit) -> ProviderHit:
        _CACHE[url] = (time.monotonic(), result)
        return result

    def _request(self, method: str, path: str, data: Optional[dict] = None) -> Optional[httpx.Response]:
        headers = {"x-apikey": settings.virustotal_api_key, "accept": "application/json"}
        url = f"{settings.virustotal_api_url.rstrip('/')}{path}"
        # URL/domain identifiers only — never email bodies.
        return request_with_retry(
            method,
            url,
            headers=headers,
            data=data,
            timeout=12,
            client=self._client,
            retry_transient=True,
        )


def _url_id(url: str) -> str:
    return base64.urlsafe_b64encode(url.encode()).decode().strip("=")


def _url_from_id(identifier: str) -> str:
    padding = "=" * (-len(identifier) % 4)
    return base64.urlsafe_b64decode(identifier + padding).decode()


def _domain_names(host: str) -> list[str]:
    labels = [part for part in host.split(".") if part]
    names = [host]
    if labels and labels[0] == "www" and len(labels) > 2:
        names.append(".".join(labels[1:]))
    return names


def _finished(hit: ProviderHit) -> bool:
    return hit.status in {"malicious", "suspicious", "no_detection"}


def _from_attributes(payload: dict, source: str) -> ProviderHit:
    attributes = ((payload.get("data") or {}).get("attributes") or {})
    stats = attributes.get("last_analysis_stats") or attributes.get("stats") or {}
    if not stats or attributes.get("status") in {"queued", "in-progress"}:
        return ProviderHit("virustotal", "pending", {"source": source})
    malicious = int(stats.get("malicious") or 0)
    suspicious = int(stats.get("suspicious") or 0)
    status = "malicious" if malicious else "suspicious" if suspicious else "no_detection"
    engines = []
    for name, item in (attributes.get("last_analysis_results") or {}).items():
        if isinstance(item, dict) and item.get("category") in {"malicious", "suspicious"}:
            engines.append(name)
    detail = {
        "source": source,
        "malicious": malicious,
        "suspicious": suspicious,
        "harmless": int(stats.get("harmless") or 0),
        "undetected": int(stats.get("undetected") or 0),
        "timeout": int(stats.get("timeout") or 0),
        "reputation": attributes.get("reputation"),
        "last_analysis": attributes.get("last_analysis_date") or "",
        "engines": engines[:8],
    }
    return ProviderHit("virustotal", status, detail)


def _merge(hits: list[ProviderHit]) -> ProviderHit:
    usable = [item for item in hits if item.status not in {"error", "unavailable", "missing"}]
    if not usable:
        errors = [item for item in hits if item.status == "error"]
        return errors[0] if errors else ProviderHit("virustotal", "pending", {"source": "analysis"})
    chosen = usable[0]
    for item in usable[1:]:
        if (_rank(item.status), _coverage(item)) > (_rank(chosen.status), _coverage(chosen)):
            chosen = item
    detail = dict(chosen.detail)
    detail["sources"] = ",".join(str(item.detail.get("source") or "") for item in usable if item.detail.get("source"))
    return ProviderHit("virustotal", chosen.status, detail)


def _coverage(hit: ProviderHit) -> int:
    return sum(int(hit.detail.get(key) or 0) for key in ("malicious", "suspicious", "harmless", "undetected"))


def _rank(status: str) -> int:
    return {"malicious": 4, "suspicious": 3, "no_detection": 2, "pending": 1}.get(status, 0)
