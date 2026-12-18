"""Phase 12: retries, incomplete reporting, failed ≠ safe."""

from __future__ import annotations

from types import SimpleNamespace

import httpx

from app.services.threats.engine import report_from_scan
from app.services.threats.httputil import request_with_retry
from app.services.threats.result import ProviderHit
from app.services.threats.calculator import from_hits


def test_request_retries_once_on_transient_failure(monkeypatch):
    calls = {"n": 0}

    def fake_request(method, url, headers=None, params=None, data=None, timeout=None):
        calls["n"] += 1
        if calls["n"] == 1:
            return httpx.Response(503, request=httpx.Request(method, url))
        return httpx.Response(200, json={"ok": True}, request=httpx.Request(method, url))

    monkeypatch.setattr(httpx, "request", fake_request)
    monkeypatch.setattr("app.services.threats.httputil.time.sleep", lambda *_: None)
    response = request_with_retry("GET", "https://example.test/x", timeout=1)
    assert response is not None
    assert response.status_code == 200
    assert calls["n"] == 2


def test_failed_providers_are_not_scored_as_safe():
    result = from_hits(
        [
            ProviderHit("virustotal", "error", {"reason": "unreachable"}),
            ProviderHit("safe_browsing", "unavailable"),
            ProviderHit("whois", "error", {"reason": "quota"}),
        ]
    )
    assert result.risk_score is None
    assert result.verdict == "Unknown"
    assert "not a safe" in result.explanation.lower()


def test_partial_scan_report_marks_incomplete():
    scan = SimpleNamespace(
        providers=[
            {"name": "virustotal", "status": "error", "reason": "unreachable"},
            {"name": "safe_browsing", "status": "no_detection", "matched": "no"},
            {"name": "whois", "status": "unavailable"},
        ],
        findings=[],
        risk_score=12,
        level="low",
        confidence="Low",
        verdict="Safe",
        summary="Safe Browsing reported no match.",
        created_at=__import__("datetime").datetime(2024, 1, 1),
    )
    report = report_from_scan("https://example.com", scan)
    assert report["scanStatus"] == "partial"
    assert report["incomplete"] is True
    assert "virustotal" in report["failedProviders"]
    assert "incomplete" in report["summary"].lower()
