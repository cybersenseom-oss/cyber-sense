import socket
from datetime import datetime, timezone
from types import SimpleNamespace

import httpx

from app.services.scanning import assess
from app.services.threats.engine import report_from_scan
from app.services.threats.result import ProviderHit


def test_clean_link_is_unknown_when_providers_are_not_configured(monkeypatch):
    monkeypatch.setattr("app.services.scanning.settings.virustotal_api_key", "")
    monkeypatch.setattr("app.services.scanning.settings.safe_browsing_api_key", "")
    monkeypatch.setattr("app.services.scanning.settings.google_safe_browsing_api_key", "")
    monkeypatch.setattr("app.services.scanning.settings.whois_api_key", "")
    monkeypatch.setattr("app.services.scanning.settings.qwen_base_url", "")
    monkeypatch.setattr("app.services.scanning.settings.qwen_model_name", "")
    monkeypatch.setattr("app.services.scanning._open_page", lambda url: ProviderHit("page", "opened", {"status_code": 200, "final_url": url, "title": "Example"}))
    result = assess("link", "https://example.com")
    assert result.verdict == "Unknown"
    assert result.level == "unknown"
    assert result.risk_score is None
    assert result.confidence == "None"
    assert {item.status for item in result.providers if item.name != "page"} == {"unavailable"}
    assert next(item for item in result.providers if item.name == "page").status == "opened"


def test_private_target_is_not_fetched():
    result = assess("link", "http://127.0.0.1/admin")
    assert "blockedTarget" in result.findings
    assert result.level == "blocked"
    assert result.verdict == "Blocked"
    assert result.risk_score is None
    assert result.confidence == "None"
    assert all(item.status == "skipped" for item in result.providers)


def test_ssrf_targets_are_blocked_before_any_outbound_request(monkeypatch):
    def refused(*_args, **_kwargs):
        raise AssertionError("blocked target left the process")

    monkeypatch.setattr("app.services.scanning.httpx.Client", refused)
    monkeypatch.setattr("app.services.scanning.ThreatIntelligenceService.lookup", refused)
    monkeypatch.setattr("app.services.scanning.destination_is_safe_to_fetch", refused)
    monkeypatch.setattr("socket.getaddrinfo", refused)
    targets = [
        "http://127.0.0.1/",
        "http://localhost/",
        "http://10.1.2.3/",
        "http://192.168.1.20/admin",
        "http://172.16.0.4/",
    ]
    for url in targets:
        result = assess("link", url)
        assert "blockedTarget" in result.findings, url
        assert result.level == "blocked", url
        assert result.verdict == "Blocked", url
        assert result.risk_score is None, url
        assert result.confidence == "None", url
        assert "not confirmed as phishing" in result.summary.lower(), url
        assert "not sent to threat intelligence" in result.summary.lower(), url
        assert {item.name for item in result.providers} == {"page", "virustotal", "safe_browsing", "whois", "qwen"}
        assert {item.status for item in result.providers} == {"skipped"}
        assert {item.detail.get("reason") for item in result.providers} == {"ssrf"}
        report = report_from_scan(
            url,
            SimpleNamespace(
                providers=result.provider_rows(),
                findings=result.findings,
                summary=result.summary,
                risk_score=result.risk_score,
                level=result.level,
                confidence=result.confidence,
                verdict=result.verdict,
                created_at=datetime.now(timezone.utc),
            ),
        )
        assert report["scanStatus"] == "blocked", url
        assert report["verdict"] == "Blocked", url
        assert report["riskScore"] is None, url
        assert "usable evidence" not in report["summary"].lower(), url
        assert "not confirmed as phishing" in report["summary"].lower(), url


def test_credential_email_is_suspicious_without_calling_providers():
    result = assess("email", "Urgent: send your password and one-time code now", share_links=False)
    assert "emailUrgency" in result.findings
    assert "emailCredentials" in result.findings
    assert result.verdict == "Suspicious"
    assert result.risk_score is not None and result.risk_score >= 45
    assert {item.name for item in result.providers} == {"virustotal", "safe_browsing", "whois", "qwen"}
    assert {item.status for item in result.providers} == {"unavailable"}


def test_link_check_opens_the_page_and_reads_the_title(monkeypatch):
    def handler(request: httpx.Request) -> httpx.Response:
        assert request.url.host == "example.com"
        return httpx.Response(200, headers={"content-type": "text/html"}, text="<html><title>Example Domain</title><input type='password'></html>")

    monkeypatch.setattr(
        "app.services.scanning.destination_is_safe_to_fetch",
        lambda url: url.startswith("https://example.com"),
    )
    monkeypatch.setattr("app.services.scanning.httpx.Client", _mock_client(handler))
    result = _open_only("https://example.com/path")
    assert result.status == "opened"
    assert result.detail["status_code"] == 200
    assert result.detail["title"] == "Example Domain"
    assert result.detail["password_form"] == "yes"
    assert result.detail["final_url"] == "https://example.com/path"


def test_link_check_does_not_follow_a_private_redirect(monkeypatch):
    def handler(request: httpx.Request) -> httpx.Response:
        assert request.url.host != "127.0.0.1"
        return httpx.Response(302, headers={"location": "http://127.0.0.1/secret"})

    monkeypatch.setattr(
        "app.services.scanning.destination_is_safe_to_fetch",
        lambda url: "127.0.0.1" not in url and "localhost" not in url,
    )
    monkeypatch.setattr("app.services.scanning.httpx.Client", _mock_client(handler))
    result = _open_only("https://example.com")
    assert result.status == "error"
    assert result.detail["reason"] == "blocked_redirect"


def _open_only(url: str):
    from app.services.scanning import _open_page

    return _open_page(url)


_RealClient = httpx.Client


def _mock_client(handler):
    transport = httpx.MockTransport(handler)

    class Client:
        def __init__(self, *args, **kwargs):
            self._inner = _RealClient(transport=transport)

        def __enter__(self):
            return self._inner.__enter__()

        def __exit__(self, *args):
            return self._inner.__exit__(*args)

    return Client


def test_proxy_link_with_a_hidden_http_destination_is_not_safe(monkeypatch):
    def lookup(self, value):
        return [
            ProviderHit("virustotal", "no_detection", {"malicious": 0, "suspicious": 0, "harmless": 70, "undetected": 10}),
            ProviderHit("safe_browsing", "no_detection"),
            ProviderHit("whois", "ok", {"age_days": 4000, "registrar": "Example"}),
        ]

    monkeypatch.setattr("app.services.scanning.ThreatIntelligenceService.lookup", lookup)
    monkeypatch.setattr("app.services.scanning._open_page", lambda url: ProviderHit("page", "opened", {"status_code": 200, "final_url": url}))
    monkeypatch.setattr("app.services.scanning.settings.qwen_base_url", "")
    monkeypatch.setattr("app.services.scanning.settings.qwen_model_name", "")
    wrapped = "https://mcas-proxyweb.mcas.ms/certificate-checker?login=false&originalUrl=http%3A%2F%2Faccount-update.example.com.mcas.ms%3FMcasTsid%3D28375&McasCSRF=e27dd92b8fa9ca698724ac7feff0df5c8af75901cb61b4008fc71219101e06a7"
    result = assess("link", wrapped)
    assert "hiddenDestination" in result.findings
    assert "notHttps" in result.findings
    assert "suspiciousWords" in result.findings
    assert result.verdict == "Malicious"
    assert result.level == "high"
    assert result.risk_score is not None and result.risk_score >= 70

    clean = assess("link", "https://example.com")
    assert "hiddenDestination" not in clean.findings
    assert clean.verdict == "Safe"
    assert clean.risk_score is not None and clean.risk_score <= 24


def test_plain_email_with_no_warning_signs_is_safe():
    result = assess("email", "Hello, tomorrow's meeting is at 10 in the office.", share_links=False)
    assert result.findings == []
    assert result.verdict == "Safe"
    assert result.level == "low"
    assert result.risk_score == 8
    assert result.confidence == "Low"


def test_unsupported_scheme_is_rejected():
    result = assess("link", "file:///etc/passwd")
    assert result.findings == ["invalidLink"]
    assert result.verdict == "Malicious"
    assert result.risk_score == 85
