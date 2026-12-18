from __future__ import annotations

import logging
import math
from dataclasses import dataclass
from typing import Optional

from app.services.threats.result import ProviderHit

logger = logging.getLogger(__name__)

_WEIGHTS = {
    "safe_browsing": 0.6,
    "virustotal": 0.5,
    "qwen": 0.3,
    "whois": 0.2,
}
_SOURCE_ORDER = ("safe_browsing", "virustotal", "qwen", "whois")
_MIN_P = 0.02
_MAX_P = 0.98


@dataclass
class RiskInputs:
    virustotal: Optional[float] = None
    safe_browsing: Optional[float] = None
    whois: Optional[float] = None
    qwen: Optional[float] = None
    malicious_engines: Optional[int] = None
    safe_browsing_match: Optional[bool] = None
    whois_age_days: Optional[int] = None
    allowlisted: bool = False


@dataclass
class RiskResult:
    risk_score: Optional[int]
    verdict: str
    confidence: str
    sources_used: list[str]
    explanation: str
    probabilities: dict[str, Optional[float]]


def calculate(inputs: RiskInputs) -> RiskResult:
    probabilities = {
        "virustotal": _clamp_or_none(inputs.virustotal),
        "safe_browsing": _clamp_or_none(inputs.safe_browsing),
        "whois": _clamp_or_none(inputs.whois),
        "qwen": _clamp_or_none(inputs.qwen),
    }
    used = [name for name in _SOURCE_ORDER if probabilities[name] is not None]
    confidence = _confidence(len(used))
    if not used:
        explanation = "No threat source returned a usable result. This is not a safe verdict."
        logger.info("risk score=none verdict=Unknown confidence=None used=")
        return RiskResult(None, "Unknown", "None", [], explanation, probabilities)

    z = 0.0
    for name in used:
        z += _WEIGHTS[name] * _logit(probabilities[name])
    score = _logistic(z)
    strong = bool(inputs.safe_browsing_match) or (inputs.malicious_engines is not None and inputs.malicious_engines >= 5)
    if strong:
        score = max(score, 85.0)
    elif inputs.allowlisted:
        score = min(score, 10.0)
    final = _round_score(score)
    verdict = _verdict(final)
    explanation = _explain(final, verdict, confidence, inputs, probabilities, used, strong)
    logger.info("risk score=%s verdict=%s confidence=%s used=%s", final, verdict, confidence, ",".join(used))
    return RiskResult(final, verdict, confidence, used, explanation, probabilities)


def from_hits(hits: list[ProviderHit], allowlisted: bool = False) -> RiskResult:
    by_name = {item.name: item for item in hits}
    vt = by_name.get("virustotal")
    gsb = by_name.get("safe_browsing")
    whois = by_name.get("whois")
    qwen = by_name.get("qwen")
    engines = _malicious_engines(vt)
    age = _age_days(whois)
    return calculate(
        RiskInputs(
            virustotal=None if engines is None else _virustotal_probability(engines),
            safe_browsing=_safe_browsing_probability(gsb),
            whois=None if age is None else _whois_probability(age),
            qwen=_qwen_probability(qwen),
            malicious_engines=engines,
            safe_browsing_match=True if gsb is not None and gsb.status == "malicious" else False if gsb is not None and gsb.status == "no_detection" else None,
            whois_age_days=age,
            allowlisted=allowlisted,
        )
    )


def _virustotal_probability(malicious: int) -> float:
    return _clamp(1 - math.exp(-0.35 * malicious))


def _safe_browsing_probability(hit: Optional[ProviderHit]) -> Optional[float]:
    if hit is None or hit.status not in {"malicious", "no_detection"}:
        return None
    return 0.95 if hit.status == "malicious" else 0.30


def _whois_probability(age: int) -> float:
    if age < 7:
        return 0.70
    if age < 30:
        return 0.50
    if age < 365:
        return 0.25
    return 0.10


def _qwen_probability(hit: Optional[ProviderHit]) -> Optional[float]:
    if hit is None or hit.status != "ok":
        return None
    value = hit.detail.get("phishing_probability")
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    if value < 0 or value > 1:
        return None
    return float(value)


def _malicious_engines(hit: Optional[ProviderHit]) -> Optional[int]:
    if hit is None or hit.status not in {"malicious", "suspicious", "no_detection"}:
        return None
    value = hit.detail.get("malicious")
    if isinstance(value, bool) or not isinstance(value, (int, float)):
        return None
    if value < 0:
        return None
    return int(value)


def _age_days(hit: Optional[ProviderHit]) -> Optional[int]:
    if hit is None or hit.status != "ok":
        return None
    value = hit.detail.get("age_days")
    if isinstance(value, bool) or not isinstance(value, int) or value < 0:
        return None
    return value


def _clamp_or_none(value: Optional[float]) -> Optional[float]:
    if value is None:
        return None
    if isinstance(value, bool) or value != value or value in {float("inf"), float("-inf")}:
        return None
    return _clamp(float(value))


def _clamp(value: float) -> float:
    return min(_MAX_P, max(_MIN_P, value))


def _logit(probability: float) -> float:
    bounded = _clamp(probability)
    return math.log(bounded / (1 - bounded))


def _logistic(z: float) -> float:
    if z >= 60:
        return 100.0
    if z <= -60:
        return 0.0
    return 100.0 / (1 + math.exp(-z))


def _round_score(score: float) -> int:
    rounded = int(math.floor(score + 0.5))
    return min(100, max(0, rounded))


def _verdict(score: int) -> str:
    if score <= 24:
        return "Safe"
    if score <= 59:
        return "Suspicious"
    return "Malicious"


def _confidence(count: int) -> str:
    if count <= 0:
        return "None"
    ratio = count / 4
    if ratio >= 0.75:
        return "High"
    if ratio >= 0.50:
        return "Medium"
    return "Low"


def _explain(score: int, verdict: str, confidence: str, inputs: RiskInputs, probabilities: dict, used: list[str], strong: bool) -> str:
    reasons = [f"Score {score}/100, verdict {verdict}. Confidence is {confidence} because {len(used)} of 4 sources answered."]
    if "virustotal" in used:
        reasons.append(f"VirusTotal reported {inputs.malicious_engines} malicious engines.")
    if "safe_browsing" in used:
        reasons.append("Google Safe Browsing matched a threat." if inputs.safe_browsing_match else "Google Safe Browsing reported no match.")
    if "whois" in used:
        reasons.append(f"The domain is {inputs.whois_age_days} days old.")
    if "qwen" in used:
        reasons.append(f"Qwen phishing probability is {probabilities['qwen']:.2f}.")
    if strong:
        reasons.append("Strong threat evidence keeps the score at 85 or higher.")
    elif inputs.allowlisted:
        reasons.append("The domain is allowlisted and there is no strong threat evidence, so the score is capped at 10.")
    reasons.append("A clear result is not a guarantee.")
    return " ".join(reasons)
