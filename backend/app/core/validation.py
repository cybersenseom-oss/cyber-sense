"""Shared input validation helpers (Phase 7).

Syntactic URL/host checks live here and in `threats.targets.parse_target`.
Outbound fetches must also call `destination_is_safe_to_fetch` so DNS answers
cannot rebind a public hostname to a private address.
"""

from __future__ import annotations

import ipaddress
import re
import socket
from typing import Optional
from urllib.parse import urlparse

from app.services.threats.targets import parse_target

_BLOCKED_SCHEMES = ("javascript:", "data:", "file:", "vbscript:", "blob:")
_OTP_RE = re.compile(r"^\d{6}$")
_DEVICE_RE = re.compile(r"^[\w .+\-()#]{1,80}$", re.UNICODE)
_COUNTRY_RE = re.compile(r"^\+?[0-9]{1,6}$")
_PHONE_RE = re.compile(r"^[0-9+\-\s()]{4,20}$")


def reject_dangerous_scheme(value: str) -> None:
    lowered = value.strip().lower()
    if any(lowered.startswith(scheme) for scheme in _BLOCKED_SCHEMES):
        raise ValueError("Unsupported URL scheme")


def require_otp_code(value: str) -> str:
    text = value.strip()
    if not _OTP_RE.fullmatch(text):
        raise ValueError("OTP must be exactly 6 digits")
    return text


def require_device_name(value: str) -> str:
    text = " ".join((value or "Unknown device").split())[:80] or "Unknown device"
    if not _DEVICE_RE.fullmatch(text):
        raise ValueError("Invalid device name")
    return text


def require_country_code(value: str) -> str:
    text = value.strip()
    if not _COUNTRY_RE.fullmatch(text):
        raise ValueError("Invalid country code")
    return text


def require_phone_national(value: str) -> str:
    text = value.strip()
    if not _PHONE_RE.fullmatch(text):
        raise ValueError("Invalid phone number")
    return text


def require_scan_target(value: str) -> str:
    text = " ".join(value.strip().split())
    if not text or len(text) > 2048:
        raise ValueError("Invalid or blocked target")
    reject_dangerous_scheme(text)
    if parse_target(text) is None:
        raise ValueError("Invalid or blocked target")
    return text


def host_addresses_are_public(host: str) -> bool:
    """Resolve host and reject private/loopback/link-local/reserved answers."""
    name = (host or "").strip("[]").lower().rstrip(".")
    if not name:
        return False
    try:
        literal = ipaddress.ip_address(name)
    except ValueError:
        literal = None
    if literal is not None:
        return _public_ip(literal)

    try:
        answers = socket.getaddrinfo(name, None)
    except socket.gaierror:
        return False
    if not answers:
        return False
    seen = False
    for item in answers:
        ip_text = item[4][0]
        try:
            address = ipaddress.ip_address(ip_text)
        except ValueError:
            return False
        if not _public_ip(address):
            return False
        seen = True
    return seen


def _public_ip(address: ipaddress.IPv4Address | ipaddress.IPv6Address) -> bool:
    return not (
        address.is_private
        or address.is_loopback
        or address.is_link_local
        or address.is_reserved
        or address.is_multicast
        or address.is_unspecified
    )


def destination_is_safe_to_fetch(url: str) -> bool:
    """True when the URL passes parse_target and DNS resolves only to public IPs."""
    target = parse_target(url)
    if target is None:
        return False
    return host_addresses_are_public(target.host)


def hostname_from_url(url: str) -> Optional[str]:
    parsed = urlparse(url if "://" in url else f"https://{url}")
    host = (parsed.hostname or "").strip("[]")
    return host or None
