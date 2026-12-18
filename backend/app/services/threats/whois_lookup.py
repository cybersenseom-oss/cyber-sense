from __future__ import annotations

from datetime import datetime, timezone
from typing import TYPE_CHECKING, Optional

from app.core.config import settings
from app.services.threats.httputil import request_with_retry
from app.services.threats.result import ProviderHit
from app.services.threats.targets import Target

if TYPE_CHECKING:
    import httpx

_REDACTED = ("redacted", "privacy", "withheld", "protected", "not disclosed", "data protected")


class WhoisService:
    """Public registration lookup through the who.is API.

    The key prefix used by that service identifies a WHOIS/RDAP lookup account.
    It is not a domain-reseller account, so reseller operations are not called.
    """

    def __init__(self, client: Optional["httpx.Client"] = None) -> None:
        self._client = client

    def lookup(self, target: Target) -> ProviderHit:
        if not target.domain:
            return ProviderHit("whois", "skipped", {"reason": "not_a_domain"})
        if not settings.whois_api_key:
            return ProviderHit("whois", "unavailable")
        url = f"{settings.whois_api_url.rstrip('/')}/whois/{target.domain}"
        headers = {"Authorization": f"Bearer {settings.whois_api_key}", "accept": "application/json"}
        # Domain only — never an email body.
        response = request_with_retry(
            "GET",
            url,
            headers=headers,
            timeout=12,
            client=self._client,
            retry_transient=True,
        )
        if response is None:
            return ProviderHit("whois", "error", {"reason": "unreachable"})
        if response.status_code == 404:
            return ProviderHit("whois", "ok", {"reason": "no_record"})
        if response.status_code == 429:
            return ProviderHit("whois", "error", {"reason": "quota"})
        if response.status_code >= 300:
            return ProviderHit("whois", "error", {"reason": f"http_{response.status_code}"})
        return _record(response.json(), target.domain)


def _record(body: dict, domain: str) -> ProviderHit:
    if not isinstance(body, dict):
        return ProviderHit("whois", "error", {"reason": "invalid_response"})
    events = body.get("events") if isinstance(body.get("events"), list) else []
    registered = _event_date(events, ("registration", "registered", "creation"))
    updated = _event_date(events, ("last changed", "last update", "changed", "updated"))
    expires = _event_date(events, ("expiration", "expiry", "expires"))
    nameservers = [str(item) for item in body.get("nameservers") or [] if item][:6]
    statuses = [str(item) for item in body.get("statuses") or body.get("status") or [] if item][:6]
    registrant, privacy = _registrant(body.get("contacts"))
    age = _age_days(registered)
    detail = {
        "domain": str(body.get("domain") or domain),
        "registrar": body.get("registrar") or "",
        "registered": registered or "",
        "updated": updated or "",
        "expires": expires or "",
        "age_days": age if age is not None else "",
        "expiration_status": _expiration(expires),
        "statuses": statuses,
        "nameservers": nameservers,
        "privacy": privacy,
        "registrant": registrant,
    }
    return ProviderHit("whois", "ok", detail)


def _event_date(events: list, names: tuple[str, ...]) -> Optional[str]:
    for event in events:
        if not isinstance(event, dict):
            continue
        action = str(event.get("event_action") or event.get("action") or "").lower()
        if not any(name in action for name in names):
            continue
        raw = str(event.get("event_date") or event.get("date") or "")[:10]
        if _parse_day(raw):
            return raw
    return None


def _parse_day(value: str) -> Optional[datetime]:
    try:
        return datetime.strptime(value[:10], "%Y-%m-%d").replace(tzinfo=timezone.utc)
    except ValueError:
        return None


def _age_days(registered: Optional[str]) -> Optional[int]:
    parsed = _parse_day(registered or "")
    if parsed is None:
        return None
    return max(0, (datetime.now(timezone.utc) - parsed).days)


def _expiration(expires: Optional[str]) -> str:
    parsed = _parse_day(expires or "")
    if parsed is None:
        return "unknown"
    days = (parsed - datetime.now(timezone.utc)).days
    if days < 0:
        return "expired"
    if days <= 30:
        return "expiring"
    return "active"


def _registrant(contacts) -> tuple[str, str]:
    if not isinstance(contacts, dict) or not contacts:
        return "", "unknown"
    registrant = contacts.get("registrant") if isinstance(contacts.get("registrant"), dict) else contacts
    if not isinstance(registrant, dict):
        return "", "unknown"
    name = str(registrant.get("name") or registrant.get("organization") or "").strip()
    folded = name.lower()
    if not name or any(marker in folded for marker in _REDACTED):
        return "", "yes"
    return name[:120], "no"
