from __future__ import annotations

from app.services.threats.calculator import from_hits
from app.services.threats.result import ProviderHit


_STRUCTURAL = {
    "notHttps",
    "ipHost",
    "userInfo",
    "punycode",
    "longUrl",
    "manySubdomains",
    "shortener",
    "suspiciousWords",
    "brandMismatch",
    "hiddenDestination",
    "emailLink",
    "emailUrgency",
    "emailCredentials",
    "emailThreat",
}


def combine(findings: list[str], providers: list[ProviderHit], allowlisted: bool = False) -> tuple[str, str, int | None, str, list[str], str]:
    unique = list(dict.fromkeys(findings))
    extra = _signal_findings(providers)
    if "blockedTarget" in unique or "invalidLink" in unique:
        summary = "The address is not a public page, so it was not sent to the threat sources. This is not a safe verdict."
        return "high", "Malicious", 85, summary, extra, "None"
    result = from_hits(providers, allowlisted=allowlisted)
    score, note = _raise_for_structure(result.risk_score, unique)
    if score is None:
        return "unknown", "Unknown", None, result.explanation, extra, result.confidence
    level, verdict = _label(score)
    summary = result.explanation
    confidence = result.confidence
    if note and (result.risk_score is None or score > result.risk_score):
        summary = f"{summary} {note}".strip()
        if confidence == "None":
            confidence = "Low"
    return level, verdict, score, summary, extra, confidence


def _raise_for_structure(score: int | None, findings: list[str]) -> tuple[int | None, str]:
    structural = [code for code in findings if code in _STRUCTURAL]
    if "hiddenDestination" in structural or len(structural) >= 3:
        floor = 75
        note = "The address hides a different destination or combines several warning signs, so a clean check of the outer domain does not make it safe."
    elif structural:
        floor = 45
        note = "Warning signs in the message raised the score. A clean reputation result does not remove them."
    else:
        return score, ""
    if score is None:
        return floor, note
    return max(score, floor), note


def _label(score: int) -> tuple[str, str]:
    if score >= 60:
        return "high", "Malicious"
    if score >= 25:
        return "caution", "Suspicious"
    return "low", "Safe"


def _signal_findings(providers: list[ProviderHit]) -> list[str]:
    extra: list[str] = []
    for item in providers:
        if item.name == "safe_browsing" and item.status == "malicious":
            threats = item.detail.get("threats") or []
            mapping = {
                "MALWARE": "safeBrowsingMalware",
                "SOCIAL_ENGINEERING": "safeBrowsingSocial",
                "UNWANTED_SOFTWARE": "safeBrowsingUnwanted",
                "POTENTIALLY_HARMFUL_APPLICATION": "safeBrowsingHarmful",
            }
            matched = [mapping[name] for name in threats if name in mapping]
            extra.extend(matched or ["safeBrowsingMalware"])
        if item.name == "virustotal" and item.status == "malicious":
            extra.append("virusTotalMalicious")
        elif item.name == "virustotal" and item.status == "suspicious":
            extra.append("virusTotalSuspicious")
    return list(dict.fromkeys(extra))
