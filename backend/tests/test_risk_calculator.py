import math

import httpx

from app.services.scanning import _qwen
from app.services.threats.calculator import RiskInputs, calculate, from_hits
from app.services.threats.result import ProviderHit


def _logit(probability: float) -> float:
    bounded = min(0.98, max(0.02, probability))
    return math.log(bounded / (1 - bounded))


def _expected(parts: list[tuple[float, float]], *, strong: bool = False, allowlisted: bool = False) -> int:
    z = sum(weight * _logit(probability) for weight, probability in parts)
    if z >= 60:
        score = 100.0
    elif z <= -60:
        score = 0.0
    else:
        score = 100.0 / (1 + math.exp(-z))
    if strong:
        score = max(score, 85.0)
    elif allowlisted:
        score = min(score, 10.0)
    return min(100, max(0, int(math.floor(score + 0.5))))


def test_clean_old_domain_is_safe():
    vt = 1 - math.exp(0)
    result = calculate(RiskInputs(virustotal=vt, safe_browsing=0.30, whois=0.10, qwen=0.05, malicious_engines=0, safe_browsing_match=False, whois_age_days=4000))
    expected = _expected([(0.5, 0.02), (0.6, 0.30), (0.2, 0.10), (0.3, 0.05)])
    assert result.risk_score == expected
    assert result.verdict == "Safe"
    assert result.confidence == "High"
    assert result.sources_used == ["safe_browsing", "virustotal", "qwen", "whois"]


def test_borderline_link_is_suspicious():
    result = calculate(RiskInputs(virustotal=1 - math.exp(-0.35), safe_browsing=0.30, malicious_engines=1, safe_browsing_match=False))
    assert result.verdict == "Suspicious"
    assert result.confidence == "Medium"
    assert 25 <= result.risk_score <= 59


def test_obvious_phishing_is_malicious_and_not_below_85():
    result = calculate(RiskInputs(virustotal=1 - math.exp(-0.35 * 5), safe_browsing=0.95, malicious_engines=5, safe_browsing_match=True))
    assert result.verdict == "Malicious"
    assert result.risk_score >= 85
    assert "85 or higher" in result.explanation


def test_whois_and_virustotal_failures_are_excluded():
    hits = [
        ProviderHit("virustotal", "error", {"reason": "unreachable"}),
        ProviderHit("whois", "error", {"reason": "timeout"}),
        ProviderHit("safe_browsing", "no_detection"),
        ProviderHit("qwen", "ok", {"phishing_probability": 0.20}),
    ]
    result = from_hits(hits)
    assert result.probabilities["virustotal"] is None
    assert result.probabilities["whois"] is None
    assert result.probabilities["safe_browsing"] == 0.30
    assert result.sources_used == ["safe_browsing", "qwen"]
    assert result.confidence == "Medium"
    assert result.verdict != "Safe" or result.risk_score is not None


def test_allowlisted_domain_is_capped_at_10():
    result = calculate(RiskInputs(safe_browsing=0.30, whois=0.70, safe_browsing_match=False, whois_age_days=1, allowlisted=True))
    assert result.risk_score <= 10
    assert result.verdict == "Safe"
    assert "capped at 10" in result.explanation


def test_strong_threat_overrides_the_allowlist():
    result = calculate(RiskInputs(safe_browsing=0.95, safe_browsing_match=True, whois=0.10, whois_age_days=4000, allowlisted=True))
    assert result.risk_score >= 85
    assert result.verdict == "Malicious"
    assert "capped at 10" not in result.explanation


def test_all_sources_unavailable_is_unknown():
    result = calculate(RiskInputs())
    assert result.risk_score is None
    assert result.verdict == "Unknown"
    assert result.confidence == "None"
    assert "not a safe verdict" in result.explanation


def test_invalid_qwen_probability_is_left_out():
    hits = [
        ProviderHit("qwen", "ok", {"phishing_probability": 1.4}),
        ProviderHit("qwen", "error", {"reason": "invalid_probability"}),
        ProviderHit("safe_browsing", "no_detection"),
    ]
    invalid = from_hits([hits[0], hits[2]])
    failed = from_hits([hits[1], hits[2]])
    assert invalid.probabilities["qwen"] is None
    assert failed.probabilities["qwen"] is None
    assert invalid.sources_used == ["safe_browsing"]
    assert failed.confidence == "Low"


def test_qwen_timeout_does_not_become_a_safe_probability(monkeypatch):
    monkeypatch.setattr("app.services.scanning.settings.qwen_base_url", "http://qwen.local")
    monkeypatch.setattr("app.services.scanning.settings.qwen_model_name", "qwen")

    def raise_timeout(*args, **kwargs):
        raise httpx.TimeoutException("timed out")

    monkeypatch.setattr("app.services.scanning.httpx.post", raise_timeout)
    hit = _qwen("example.com")
    result = from_hits([hit, ProviderHit("virustotal", "error", {"reason": "timeout"})])
    # Phase 11/12: timeouts are explicit provider statuses, never treated as safe.
    assert hit.status == "timeout"
    assert result.probabilities["qwen"] is None
    assert result.verdict == "Unknown"
    assert result.risk_score is None


def test_partial_response_uses_only_the_source_that_answered():
    result = from_hits([ProviderHit("whois", "ok", {"age_days": 3, "registrar": "Example"})])
    assert result.sources_used == ["whois"]
    assert result.confidence == "Low"
    assert result.probabilities["virustotal"] is None
    assert result.probabilities["safe_browsing"] is None
    assert result.probabilities["qwen"] is None
    assert result.verdict == "Suspicious"
    assert 25 <= result.risk_score <= 59
