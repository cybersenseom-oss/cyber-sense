"""Score one Gmail message with the existing email and link checks.

The message text is not sent to VirusTotal, Safe Browsing, or WHOIS.
Those services see only a link host, and the page itself is not opened.
"""

from __future__ import annotations

from app.services.scanning import assess

_VERDICTS = {"Safe": "SAFE", "Suspicious": "SUSPICIOUS", "Malicious": "MALICIOUS", "Unknown": "UNKNOWN"}
_ACTIONS = {
    "SAFE": "No strong phishing signs were found. This is not a guarantee. Do not click unexpected links.",
    "SUSPICIOUS": "Do not click links or open attachments until you verify the sender another way.",
    "MALICIOUS": "Do not click, reply, or open attachments in this message.",
    "UNKNOWN": "The check did not finish. Do not treat this message as safe.",
}


def analyze_message(parsed: dict) -> dict:
    text = "\n".join(part for part in (parsed.get("subject") or "", parsed.get("sender") or "", parsed.get("text") or "") if part)
    assessment = assess("email", text, share_links=True)
    reasons = list(assessment.findings)
    score = assessment.risk_score
    verdict = _VERDICTS.get(assessment.verdict, "UNKNOWN")
    if parsed.get("spoof"):
        reasons.append("senderMismatch")
    dangerous = [item["filename"] for item in parsed.get("attachments") or [] if item.get("dangerous")]
    if dangerous:
        reasons.append("dangerousAttachment")
    if (parsed.get("spoof") or dangerous) and verdict in {"SAFE", "UNKNOWN"}:
        verdict = "SUSPICIOUS"
        score = 25 if score is None or score < 25 else score
    urls = list(parsed.get("urls") or [])
    suspicious = urls if verdict in {"SUSPICIOUS", "MALICIOUS"} or "emailLink" in reasons or "senderMismatch" in reasons else []
    local = next((item for item in assessment.providers if item.name == "qwen"), None)
    recommendation = _ACTIONS[verdict]
    if local is not None and local.status == "ok" and local.detail.get("recommended_action"):
        recommendation = str(local.detail["recommended_action"])[:300]
    return {
        "gmail_message_id": parsed.get("id") or "",
        "sender": (parsed.get("sender") or "")[:300],
        "subject": (parsed.get("subject") or "")[:300],
        "received_at": parsed.get("received_at"),
        "risk_score": score,
        "verdict": verdict,
        "reasons": list(dict.fromkeys(reasons))[:12],
        "suspicious_urls": suspicious[:10],
        "providers": assessment.provider_rows(),
        "attachments": parsed.get("attachments") or [],
        "recommendation": recommendation,
        "local_ai": None
        if local is None
        else {
            "status": local.status,
            "phishing_probability": local.detail.get("phishing_probability"),
            "indicators": local.detail.get("indicators"),
            "explanation": local.detail.get("explanation"),
            "model": local.detail.get("model"),
            "processing_ms": local.detail.get("processing_ms"),
        },
        "scanned": True,
    }
