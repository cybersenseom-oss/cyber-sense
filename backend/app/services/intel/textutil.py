from __future__ import annotations

import hashlib
import re
from html import unescape
from urllib.parse import parse_qsl, urlencode, urlparse, urlunparse

_TAG = re.compile(r"<[^>]+>")
_SPACE = re.compile(r"\s+")
_WORD = re.compile(r"[^\W_]+", re.UNICODE)
_CVE = re.compile(r"^CVE-\d{4}-\d{4,7}$", re.IGNORECASE)

CATEGORIES = (
    "ransomware",
    "zero_day",
    "phishing",
    "malware",
    "data_breaches",
    "vulnerabilities",
    "cyber_attacks",
    "artificial_intelligence",
    "privacy",
    "networking",
    "software",
    "cybersecurity",
    "technology",
)

_RULES = (
    ("ransomware", ("ransomware",)),
    ("zero_day", ("zero-day", "zero day", "0-day", "zeroday")),
    ("phishing", ("phishing", "spearphish")),
    ("malware", ("malware", "trojan", "botnet", "infostealer")),
    ("data_breaches", ("data breach", "databreach", "leaked data", "data leak")),
    ("vulnerabilities", ("cve-", "vulnerability", "vulnerabilities", "cvss")),
    ("cyber_attacks", ("cyberattack", "cyber attack", "hacked", "intrusion", "ddos")),
    ("artificial_intelligence", ("artificial intelligence", "generative ai", "machine learning", "large language")),
    ("privacy", ("privacy", "surveillance")),
    ("networking", ("firewall", " vpn", "router")),
    ("software", ("software update", "open source", "software")),
    ("cybersecurity", ("cybersecurity", "cyber security", "infosec")),
    ("technology", ("technology", "gadget", "startup")),
)


def plain_text(value: str, limit: int = 4000) -> str:
    text = unescape(value or "")
    text = _TAG.sub(" ", text)
    text = _SPACE.sub(" ", text).strip()
    return text[:limit]


def detect_language(text: str) -> str:
    letters = [char for char in text if char.isalpha()]
    if not letters:
        return "en"
    arabic = sum(1 for char in letters if "\u0600" <= char <= "\u06FF")
    return "ar" if arabic / len(letters) >= 0.2 else "en"


def classify(title: str, description: str, default: str | None = "cybersecurity") -> str | None:
    haystack = f" {title} {description} ".lower()
    if re.search(r"\bai\b", haystack):
        return "artificial_intelligence"
    for category, needles in _RULES:
        if any(needle in haystack for needle in needles):
            return category
    return default


def news_severity(category: str) -> str:
    if category in {"ransomware", "zero_day", "data_breaches"}:
        return "high"
    if category in {"malware", "phishing", "vulnerabilities", "cyber_attacks"}:
        return "medium"
    return "info"


def cvss_severity(score: float | None, reported: str = "") -> str:
    label = (reported or "").strip().upper()
    if label in {"CRITICAL", "HIGH", "MEDIUM", "LOW", "NONE"}:
        return label
    if score is None:
        return ""
    if score >= 9:
        return "CRITICAL"
    if score >= 7:
        return "HIGH"
    if score >= 4:
        return "MEDIUM"
    if score > 0:
        return "LOW"
    return "NONE"


def valid_cve(value: str) -> str | None:
    text = (value or "").strip().upper()
    if not _CVE.match(text):
        return None
    return text


def normalize_title(title: str) -> str:
    words = _WORD.findall((title or "").lower())
    return " ".join(words)


def fingerprint(title: str) -> str:
    return hashlib.sha256(normalize_title(title).encode("utf-8")).hexdigest()


def normalize_url(value: str) -> str | None:
    parsed = urlparse((value or "").strip())
    if parsed.scheme not in {"http", "https"} or not parsed.hostname or parsed.username or parsed.password:
        return None
    host = parsed.hostname.lower().rstrip(".")
    if _blocked_host(host):
        return None
    query = [(key, item) for key, item in parse_qsl(parsed.query, keep_blank_values=False) if not key.lower().startswith("utm_")]
    path = parsed.path or ""
    if path != "/" and path.endswith("/"):
        path = path[:-1]
    return urlunparse((parsed.scheme.lower(), host, path, "", urlencode(query), ""))


def safe_image(value: str) -> str | None:
    cleaned = normalize_url(value)
    if cleaned is None or not cleaned.startswith("https://"):
        return None
    return cleaned


def _blocked_host(host: str) -> bool:
    import ipaddress

    if host in {"localhost", "metadata.google.internal", "metadata.internal"} or host.endswith(".local") or host.endswith(".localhost"):
        return True
    try:
        address = ipaddress.ip_address(host)
    except ValueError:
        return False
    return bool(address.is_private or address.is_loopback or address.is_link_local or address.is_reserved or address.is_multicast or address.is_unspecified)
