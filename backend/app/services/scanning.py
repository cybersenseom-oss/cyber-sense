import ipaddress
import re
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from typing import Optional
from urllib.parse import parse_qs, unquote, urljoin, urlparse

import httpx

from app.core.config import settings
from app.core.validation import destination_is_safe_to_fetch
from app.services.local_ai import analyze_email, analyze_hostname
from app.services.threats.engine import ThreatIntelligenceService
from app.services.threats.result import ProviderHit
from app.services.threats.risk import combine

_SHORTENERS = {"bit.ly", "tinyurl.com", "t.co", "goo.gl", "ow.ly", "is.gd", "cutt.ly", "rb.gy"}
_SUSPICIOUS = ["login", "verify", "password", "account", "secure", "update", "wallet", "confirm", "bank"]
_BRANDS = {
    "paypal": ["paypal.com"],
    "apple": ["apple.com", "icloud.com"],
    "google": ["google.com"],
    "microsoft": ["microsoft.com", "live.com", "office.com"],
    "amazon": ["amazon.com"],
    "whatsapp": ["whatsapp.com"],
    "netflix": ["netflix.com"],
}
_URGENCY = ["urgent", "immediately", "act now", "suspended", "verify your account", "limited time", "عاجل", "فورا", "تم ايقاف", "تم إيقاف", "تحقق من حساب"]
_CREDENTIALS = ["password", "one-time", "otp", "cvv", "pin code", "كلمة المرور", "رمز التحقق", "رقم البطاقة"]
_THREATS = ["account will be closed", "legal action", "سيتم إغلاق", "إجراء قانوني", "سيتم حظر"]
_URL_PATTERN = re.compile(r"https?://[^\s<>\"\]]+", re.IGNORECASE)
_BLOCKED_HOSTS = {"localhost", "metadata.google.internal", "metadata.internal"}
_REDIRECT_KEYS = {"originalurl", "url", "redirect", "redirect_uri", "dest", "destination", "continue", "next", "return", "returnurl", "q", "u", "target", "link"}


@dataclass
class ScanAssessment:
    level: str
    verdict: str
    risk_score: Optional[int]
    confidence: str
    findings: list[str]
    providers: list[ProviderHit]
    summary: str

    def provider_rows(self) -> list[dict]:
        return [item.row() for item in self.providers]


def assess(kind: str, content: str, share_links: bool = False) -> ScanAssessment:
    text = content.strip()
    if kind == "link":
        findings, hosts = _link_case(text)
        if "blockedTarget" in findings:
            return _blocked_link(findings)
    elif kind == "email":
        findings, hosts = _email_case(text)
    else:
        raise ValueError("kind")
    # External TI sees hosts/URLs only. Email bodies go only to the local model.
    providers = _providers(hosts, query=kind == "link" or share_links, open_page=kind == "link")
    if kind == "email":
        providers = [item for item in providers if item.name != "qwen"]
        providers.append(analyze_email(text).as_provider())
        findings = _merge_local_ai_findings(findings, providers[-1])
    host = _hostname(hosts[0]) if hosts else ""
    scored = _score(findings, providers, host)
    if kind == "email" and not findings and scored.verdict == "Unknown":
        return ScanAssessment(
            "low",
            "Safe",
            8,
            "Low",
            [],
            scored.providers,
            "The message text had no common phishing signs. The text was not sent to outside services. This is not a guarantee.",
        )
    return scored


def _blocked_link(findings: list[str]) -> ScanAssessment:
    """Private and internal targets never leave the process. This is not a phishing verdict."""
    names = ("page", "virustotal", "safe_browsing", "whois", "qwen")
    providers = [ProviderHit(name, "skipped", {"reason": "ssrf"}) for name in names]
    return ScanAssessment(
        "blocked",
        "Blocked",
        None,
        "None",
        list(dict.fromkeys(findings)),
        providers,
        "This address was blocked by SSRF protection before any request was sent. It was not sent to threat intelligence and was not confirmed as phishing.",
    )


def _merge_local_ai_findings(findings: list[str], hit: ProviderHit) -> list[str]:
    if hit.status != "ok":
        return findings
    probability = hit.detail.get("phishing_probability")
    try:
        value = float(probability)
    except (TypeError, ValueError):
        return findings
    merged = list(findings)
    if value >= 0.75:
        merged.append("localAiHighRisk")
    elif value >= 0.45:
        merged.append("localAiMediumRisk")
    return list(dict.fromkeys(merged))


def _link_case(text: str) -> tuple[list[str], list[str]]:
    parsed = _public_url(text)
    if parsed is None:
        return ["invalidLink"], []
    findings = _collect_link_findings(text, parsed)
    if _is_blocked_host(parsed.hostname or ""):
        findings.append("blockedTarget")
        return findings, []
    return findings, [_normalized_url(parsed)]


def _email_case(text: str) -> tuple[list[str], list[str]]:
    folded = text.lower()
    findings: list[str] = []
    if _contains(folded, _URGENCY):
        findings.append("emailUrgency")
    if _contains(folded, _CREDENTIALS):
        findings.append("emailCredentials")
    if _contains(folded, _THREATS):
        findings.append("emailThreat")
    hosts: list[str] = []
    risky = False
    for raw in _URL_PATTERN.findall(text):
        cleaned = re.sub(r"[),.;]+$", "", raw)
        parsed = _public_url(cleaned)
        if parsed is None:
            continue
        if _is_blocked_host(parsed.hostname or ""):
            findings.append("blockedTarget")
            risky = True
            continue
        nested = _collect_link_findings(cleaned, parsed)
        if nested:
            findings.extend(nested)
            risky = True
        if parsed.hostname:
            hosts.append(parsed.hostname)
    if risky:
        findings.append("emailLink")
    return findings, hosts


def _providers(hosts: list[str], query: bool, open_page: bool = False) -> list[ProviderHit]:
    names = ("virustotal", "safe_browsing", "whois", "qwen")
    if not hosts or not (query or open_page):
        return [ProviderHit(name, "unavailable") for name in names]
    target = hosts[0]
    with ThreadPoolExecutor(max_workers=2) as pool:
        intel = pool.submit(_reputation, target) if query else None
        page = pool.submit(_open_page, target) if open_page else None
        hits = intel.result() if intel is not None else [ProviderHit(name, "unavailable") for name in names]
        if page is not None:
            hits = [page.result(), *hits]
        return hits


def _reputation(target: str) -> list[ProviderHit]:
    return ThreatIntelligenceService().lookup(target) + [_qwen(_hostname(target))]


def _open_page(url: str) -> ProviderHit:
    current = url
    try:
        with httpx.Client(timeout=8, follow_redirects=False, headers={"User-Agent": "CyberSense/1.0 (link check)"}) as client:
            for _ in range(5):
                # Syntactic SSRF block + DNS resolution check (anti-rebinding).
                if not destination_is_safe_to_fetch(current):
                    return ProviderHit("page", "error", {"reason": "blocked_redirect"})
                with client.stream("GET", current) as response:
                    status_code = response.status_code
                    if status_code in {301, 302, 303, 307, 308}:
                        location = (response.headers.get("location") or "").strip()
                        if not location:
                            return ProviderHit("page", "opened", {"status_code": status_code, "final_url": current})
                        current = urljoin(current, location)
                        continue
                    content_type = response.headers.get("content-type", "")
                    chunks = []
                    size = 0
                    for chunk in response.iter_bytes():
                        chunks.append(chunk)
                        size += len(chunk)
                        if size >= 120_000:
                            break
                text = b"".join(chunks).decode("utf-8", errors="ignore") if _is_text(content_type) else ""
                detail = {"status_code": status_code, "final_url": current, "title": _page_title(text)}
                if re.search(r"type\s*=\s*['\"]password['\"]", text, re.IGNORECASE):
                    detail["password_form"] = "yes"
                return ProviderHit("page", "opened", detail)
    except httpx.HTTPError:
        return ProviderHit("page", "error", {"reason": "unreachable"})
    return ProviderHit("page", "error", {"reason": "too_many_redirects"})


def _is_text(content_type: str) -> bool:
    value = content_type.lower()
    return not value or "html" in value or "text" in value or "xml" in value or "json" in value


def _page_title(text: str) -> str:
    match = re.search(r"<title[^>]*>(.*?)</title>", text, re.IGNORECASE | re.DOTALL)
    if match is None:
        return ""
    return re.sub(r"\s+", " ", match.group(1)).strip()[:120]


def _score(findings: list[str], providers: list[ProviderHit], host: str = "") -> ScanAssessment:
    level, verdict, score, summary, extra, confidence = combine(findings, providers, allowlisted=_is_allowlisted(host))
    return ScanAssessment(level, verdict, score, confidence, list(dict.fromkeys([*findings, *extra])), providers, summary)


def _is_allowlisted(host: str) -> bool:
    names = {item.strip().lower().rstrip(".") for item in settings.allowlisted_domains.split(",") if item.strip()}
    name = host.lower().rstrip(".")
    if not name or not names:
        return False
    return any(name == item or name.endswith(f".{item}") for item in names)


def _normalized_url(parsed) -> str:
    port = f":{parsed.port}" if parsed.port else ""
    path = parsed.path or "/"
    query = f"?{parsed.query}" if parsed.query else ""
    return f"{parsed.scheme}://{parsed.hostname}{port}{path}{query}"


def _hostname(value: str) -> str:
    parsed = urlparse(value if "://" in value else f"https://{value}")
    return parsed.hostname or value


def _public_url(value: str):
    text = value.strip()
    if "://" not in text:
        text = f"https://{text}"
    parsed = urlparse(text)
    if parsed.scheme not in {"http", "https"} or not parsed.hostname:
        return None
    return parsed


def _is_blocked_host(host: str) -> bool:
    name = host.strip("[]").lower().rstrip(".")
    if name in _BLOCKED_HOSTS or name.endswith(".localhost") or name.endswith(".local"):
        return True
    try:
        address = ipaddress.ip_address(name)
    except ValueError:
        return False
    return (
        address.is_private
        or address.is_loopback
        or address.is_link_local
        or address.is_reserved
        or address.is_multicast
        or address.is_unspecified
    )


def _collect_link_findings(raw: str, parsed) -> list[str]:
    findings = _link_findings(raw, parsed)
    outer = (parsed.hostname or "").lower()
    for nested in _nested_urls(parsed):
        inner = _public_url(nested)
        if inner is None:
            continue
        findings.extend(_link_findings(nested, inner))
        inner_host = (inner.hostname or "").lower()
        if inner_host and inner_host != outer:
            findings.append("hiddenDestination")
    return findings


def _nested_urls(parsed) -> list[str]:
    found = []
    for key, values in parse_qs(parsed.query, keep_blank_values=False).items():
        if key.lower() not in _REDIRECT_KEYS:
            continue
        for value in values:
            candidate = unquote(value).strip()
            if candidate.startswith("http://") or candidate.startswith("https://"):
                found.append(candidate)
    return found


def _link_findings(raw: str, parsed) -> list[str]:
    host = (parsed.hostname or "").lower()
    haystack = f"{host}{parsed.path}{parsed.query}".lower()
    findings: list[str] = []
    if parsed.scheme == "http":
        findings.append("notHttps")
    if _is_ip(host) or ":" in host:
        findings.append("ipHost")
    if parsed.username or parsed.password:
        findings.append("userInfo")
    if "xn--" in host:
        findings.append("punycode")
    if len(raw) > 180:
        findings.append("longUrl")
    if len([part for part in host.split(".") if part]) > 4:
        findings.append("manySubdomains")
    if host in _SHORTENERS:
        findings.append("shortener")
    if _contains(haystack, _SUSPICIOUS):
        findings.append("suspiciousWords")
    if _brand_mismatch(host):
        findings.append("brandMismatch")
    return findings


def _brand_mismatch(host: str) -> bool:
    labels = host.split(".")
    for brand, official in _BRANDS.items():
        if not any(brand in label for label in labels):
            continue
        if not any(host == domain or host.endswith(f".{domain}") for domain in official):
            return True
    return False


def _is_ip(host: str) -> bool:
    try:
        ipaddress.ip_address(host.strip("[]"))
        return True
    except ValueError:
        return False


def _contains(text: str, needles: list[str]) -> bool:
    return any(needle in text for needle in needles)


def _qwen(host: str) -> ProviderHit:
    return analyze_hostname(host).as_provider()
