import json

import httpx

from app.services.scanning import assess
from app.services.threats.engine import ThreatIntelligenceService
from app.services.threats.result import ProviderHit
from app.services.threats.risk import combine
from app.services.threats.safe_browsing import GoogleSafeBrowsingService, _CACHE as browsing_cache
from app.services.threats.targets import parse_target
from app.services.threats.virustotal import VirusTotalService, _CACHE as vt_cache
from app.services.threats.whois_lookup import WhoisService


def setup_function():
    vt_cache.clear()
    browsing_cache.clear()


def test_private_and_invalid_targets_are_not_sent():
    assert parse_target("http://127.0.0.1/admin") is None
    assert parse_target("http://169.254.169.254/") is None
    assert parse_target("file:///etc/passwd") is None
    assert parse_target("not a domain") is None


def test_safe_browsing_uses_v5_get_and_does_not_call_a_match_safe(monkeypatch):
    seen = {}

    def handler(request: httpx.Request) -> httpx.Response:
        seen["method"] = request.method
        seen["path"] = request.url.path
        seen["has_key_param"] = "key" in request.url.params
        return httpx.Response(200, json={"threats": [], "cacheDuration": "300s"})

    monkeypatch.setattr("app.services.threats.safe_browsing.settings.google_safe_browsing_api_key", "test-key")
    target = parse_target("https://example.com")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = GoogleSafeBrowsingService(client).lookup(target)
    assert seen["method"] == "GET"
    assert seen["path"] == "/v5/urls:search"
    assert seen["has_key_param"] is True
    assert result.status == "no_detection"
    assert "test-key" not in json.dumps(result.detail)


def test_safe_browsing_protobuf_match_is_decoded():
    content = bytes.fromhex("0a310a2b746573747361666562726f7773696e672e61707073706f742e636f6d2f732f6d616c776172652e68746d6c12020104120308ac02")
    from app.services.threats.safe_browsing import _protobuf

    body = _protobuf(content)
    assert body["threats"][0]["threatTypes"] == ["MALWARE", "POTENTIALLY_HARMFUL_APPLICATION"]
    assert _protobuf(bytes.fromhex("120308ac02"))["threats"] == []


def test_safe_browsing_match_is_malicious(monkeypatch):
    def handler(request: httpx.Request) -> httpx.Response:
        return httpx.Response(200, json={"threats": [{"url": "http://testsafebrowsing.appspot.com/s/malware.html", "threatTypes": ["MALWARE"]}]})

    monkeypatch.setattr("app.services.threats.safe_browsing.settings.google_safe_browsing_api_key", "test-key")
    target = parse_target("http://testsafebrowsing.appspot.com/s/malware.html")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = GoogleSafeBrowsingService(client).lookup(target)
    assert result.status == "malicious"
    assert result.detail["threats"] == ["MALWARE"]


def test_virustotal_reads_existing_report_without_submitting(monkeypatch):
    calls = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append(request.method)
        return httpx.Response(
            200,
            json={"data": {"attributes": {"last_analysis_stats": {"malicious": 0, "suspicious": 0, "harmless": 70, "undetected": 10}, "reputation": 40, "last_analysis_date": 1700000000, "last_analysis_results": {}}}},
        )

    monkeypatch.setattr("app.services.threats.virustotal.settings.virustotal_api_key", "test-key")
    target = parse_target("https://example.com")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = VirusTotalService(client).lookup(target)
    assert "POST" not in calls
    assert result.status == "no_detection"
    assert result.detail["harmless"] == 70
    assert "test-key" not in json.dumps(result.detail)


def test_virustotal_uses_the_domain_report_when_the_exact_url_is_unknown(monkeypatch):
    calls = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append((request.method, request.url.path))
        if request.url.path.endswith("/domains/asyad.com"):
            return httpx.Response(
                200,
                json={"data": {"attributes": {"last_analysis_stats": {"malicious": 0, "suspicious": 0, "harmless": 62, "undetected": 18}, "reputation": 0}}},
            )
        return httpx.Response(404, json={})

    monkeypatch.setattr("app.services.threats.virustotal.settings.virustotal_api_key", "test-key")
    target = parse_target("https://www.asyad.com/ar")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = VirusTotalService(client).lookup(target)
    assert "POST" not in [item[0] for item in calls]
    assert any(path.endswith("/domains/asyad.com") for _, path in calls)
    assert result.status == "no_detection"
    assert result.detail["harmless"] == 62
    assert result.detail["undetected"] == 18


def test_virustotal_submits_a_url_only_when_no_report_exists(monkeypatch):
    calls = []

    def handler(request: httpx.Request) -> httpx.Response:
        calls.append((request.method, request.url.path))
        if request.method == "POST":
            return httpx.Response(200, json={"data": {"id": "analysis-1"}})
        if request.url.path.endswith("/analyses/analysis-1"):
            return httpx.Response(200, json={"data": {"attributes": {"status": "completed", "stats": {"malicious": 2, "suspicious": 0, "harmless": 1, "undetected": 0}}}})
        return httpx.Response(404, json={})

    monkeypatch.setattr("app.services.threats.virustotal.settings.virustotal_api_key", "test-key")
    target = parse_target("https://brand-new.example")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = VirusTotalService(client).lookup(target)
    posts = [item for item in calls if item[0] == "POST"]
    assert len(posts) == 1
    assert result.status == "malicious"
    assert result.detail["malicious"] == 2


def test_whois_keeps_only_fields_the_provider_returned(monkeypatch):
    def handler(request: httpx.Request) -> httpx.Response:
        assert request.headers["authorization"].startswith("Bearer ")
        return httpx.Response(
            200,
            json={
                "domain": "example.com",
                "registrar": "Example Registrar",
                "events": [
                    {"event_action": "registration", "event_date": "2001-03-04"},
                    {"event_action": "expiration", "event_date": "2030-03-04"},
                ],
                "nameservers": ["ns1.example.net"],
                "statuses": ["clientTransferProhibited"],
                "contacts": {"registrant": {"name": "REDACTED FOR PRIVACY"}},
            },
        )

    monkeypatch.setattr("app.services.threats.whois_lookup.settings.whois_api_key", "test-key")
    target = parse_target("example.com")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = WhoisService(client).lookup(target)
    assert result.status == "ok"
    assert result.detail["registrar"] == "Example Registrar"
    assert result.detail["registered"] == "2001-03-04"
    assert result.detail["age_days"] > 20 * 365
    assert result.detail["expiration_status"] == "active"
    assert result.detail["privacy"] == "yes"
    assert result.detail["registrant"] == ""


def test_whois_is_skipped_for_an_ip(monkeypatch):
    monkeypatch.setattr("app.services.threats.whois_lookup.settings.whois_api_key", "test-key")

    def handler(request: httpx.Request) -> httpx.Response:
        raise AssertionError("ip lookup must not call whois")

    target = parse_target("1.1.1.1")
    with httpx.Client(transport=httpx.MockTransport(handler)) as client:
        result = WhoisService(client).lookup(target)
    assert result.status == "skipped"


def test_one_provider_failure_does_not_hide_the_others(monkeypatch):
    def lookup(self, value):
        return [
            ProviderHit("virustotal", "error", {"reason": "unreachable"}),
            ProviderHit("safe_browsing", "no_detection", {"matched": "no"}),
            ProviderHit("whois", "ok", {"registrar": "Example", "age_days": 1000}),
        ]

    monkeypatch.setattr(ThreatIntelligenceService, "lookup", lookup)
    monkeypatch.setattr("app.services.scanning._open_page", lambda url: ProviderHit("page", "opened", {"status_code": 200, "final_url": url}))
    monkeypatch.setattr("app.services.scanning.settings.qwen_base_url", "")
    monkeypatch.setattr("app.services.scanning.settings.qwen_model_name", "")
    result = assess("link", "https://example.com")
    assert result.verdict == "Suspicious"
    assert result.level == "caution"
    assert result.confidence == "Medium"
    assert result.risk_score is not None and 25 <= result.risk_score <= 59
    assert {item.name: item.status for item in result.providers}["virustotal"] == "error"
    assert {item.name: item.status for item in result.providers}["safe_browsing"] == "no_detection"


def test_confirmed_threat_outranks_a_clean_provider_without_double_counting():
    providers = [
        ProviderHit("safe_browsing", "malicious", {"threats": ["SOCIAL_ENGINEERING"]}),
        ProviderHit("virustotal", "malicious", {"malicious": 4}),
        ProviderHit("whois", "ok", {"age_days": 10, "expiration_status": "active"}),
    ]
    level, verdict, score, summary, extra, confidence = combine([], providers)
    assert level == "high"
    assert verdict == "Malicious"
    assert score is not None and score >= 85
    assert confidence == "High"
    assert "safeBrowsingSocial" in extra
    assert "virusTotalMalicious" in extra
    assert "not a guarantee" in summary.lower()


def test_domain_age_alone_is_not_malicious():
    providers = [ProviderHit("whois", "ok", {"age_days": 3, "expiration_status": "active"})]
    level, verdict, score, _, _, confidence = combine([], providers)
    assert level == "caution"
    assert verdict == "Suspicious"
    assert score is not None and 25 <= score <= 59
    assert confidence == "Low"
