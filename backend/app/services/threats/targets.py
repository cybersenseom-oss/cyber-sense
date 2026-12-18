from __future__ import annotations

import ipaddress
from dataclasses import dataclass
from urllib.parse import urlparse

_BLOCKED = {"localhost", "metadata.google.internal", "metadata.internal"}


@dataclass
class Target:
    kind: str
    url: str
    host: str
    domain: str | None
    ip: str | None


def parse_target(value: str) -> Target | None:
    text = " ".join(value.strip().split())
    if not text or len(text) > 2048 or any(char.isspace() for char in text):
        return None
    if "://" not in text:
        text = f"https://{text}"
    parsed = urlparse(text)
    host = (parsed.hostname or "").strip("[]").lower().rstrip(".")
    if parsed.scheme not in {"http", "https"} or not host or parsed.username or parsed.password:
        return None
    if _blocked(host):
        return None
    port = f":{parsed.port}" if parsed.port else ""
    path = parsed.path or "/"
    query = f"?{parsed.query}" if parsed.query else ""
    url = f"{parsed.scheme}://{host}{port}{path}{query}"
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        if not _domain(host):
            return None
        return Target("domain" if parsed.path in {"", "/"} and not parsed.query else "url", url, host, host, None)
    return Target("ip", url, host, None, str(address))


def _blocked(host: str) -> bool:
    if host in _BLOCKED or host.endswith(".localhost") or host.endswith(".local"):
        return True
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        return False
    return bool(
        address.is_private
        or address.is_loopback
        or address.is_link_local
        or address.is_reserved
        or address.is_multicast
        or address.is_unspecified
    )


def _domain(host: str) -> bool:
    if len(host) > 253 or "." not in host:
        return False
    labels = host.split(".")
    if any(not label or len(label) > 63 or label.startswith("-") or label.endswith("-") for label in labels):
        return False
    return all(character.isalnum() or character in "-." or not character.isascii() for character in host)
