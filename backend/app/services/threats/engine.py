from concurrent.futures import ThreadPoolExecutor
from typing import Optional

from app.services.threats.result import ProviderHit
from app.services.threats.safe_browsing import GoogleSafeBrowsingService
from app.services.threats.targets import parse_target
from app.services.threats.virustotal import VirusTotalService
from app.services.threats.whois_lookup import WhoisService


class ThreatIntelligenceService:
    def __init__(
        self,
        virustotal: Optional[VirusTotalService] = None,
        safe_browsing: Optional[GoogleSafeBrowsingService] = None,
        whois: Optional[WhoisService] = None,
    ) -> None:
        self.virustotal = virustotal or VirusTotalService()
        self.safe_browsing = safe_browsing or GoogleSafeBrowsingService()
        self.whois = whois or WhoisService()

    def lookup(self, value: str) -> list[ProviderHit]:
        target = parse_target(value)
        if target is None:
            return [
                ProviderHit("virustotal", "unavailable"),
                ProviderHit("safe_browsing", "unavailable"),
                ProviderHit("whois", "unavailable"),
            ]
        with ThreadPoolExecutor(max_workers=3) as pool:
            jobs = {
                "virustotal": pool.submit(self.virustotal.lookup, target),
                "safe_browsing": pool.submit(self.safe_browsing.lookup, target),
                "whois": pool.submit(self.whois.lookup, target),
            }
            return [jobs[name].result() for name in ("virustotal", "safe_browsing", "whois")]

def report_from_scan(target: str, scan) -> dict:
    rows = {item.get("name"): item for item in scan.providers if isinstance(item, dict)}
    names = ("virustotal", "safe_browsing", "whois")
    answered = [rows.get(name) for name in names if (rows.get(name) or {}).get("status") not in {None, "unavailable", "error"}]
    failed = [name for name in names if (rows.get(name) or {}).get("status") in {"unavailable", "error", None}]
    parsed = parse_target(target)
    ssrf_blocked = "blockedTarget" in (scan.findings or [])
    invalid = "invalidLink" in (scan.findings or [])
    if ssrf_blocked:
        status = "blocked"
    elif parsed is None or invalid:
        status = "failed"
    elif answered and failed:
        status = "partial"
    elif answered:
        status = "completed"
    else:
        status = "failed"
    summary = scan.summary or ""
    if status == "blocked":
        summary = summary.strip()
    elif status == "partial" and "incomplete" not in summary.lower():
        summary = f"{summary} Some threat sources did not answer, so the analysis is incomplete.".strip()
    elif status == "failed" and "not a safe" not in summary.lower():
        summary = f"{summary} Threat sources did not return usable evidence. This is not a safe verdict.".strip()
    return {
        "target": parsed.host if parsed else target.strip()[:240],
        "scanStatus": status,
        "incomplete": status in {"partial", "failed"},
        "failedProviders": failed,
        "riskScore": scan.risk_score,
        "riskLevel": scan.level,
        "confidence": getattr(scan, "confidence", "None"),
        "providers": {
            "virustotal": rows.get("virustotal") or {},
            "whois": rows.get("whois") or {},
            "googleSafeBrowsing": rows.get("safe_browsing") or {},
        },
        "findings": list(scan.findings or []),
        "verdict": scan.verdict,
        "summary": summary,
        "scannedAt": scan.created_at.isoformat(),
    }
