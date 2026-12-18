import pytest

from app.core.errors import AppError
from app.services.intel.epss import parse_scores
from app.services.intel.kev import parse_catalog
from app.services.intel.nvd import parse_cve
from app.services.intel.rss import parse_feed
from app.services.intel.textutil import classify, cvss_severity, detect_language, fingerprint, normalize_url


RSS = """<?xml version="1.0"?>
<rss><channel>
<item>
<title>Ransomware gang hits a hospital</title>
<link>https://example.com/story?utm_source=feed</link>
<description>&lt;p&gt;A ransomware note appeared.&lt;/p&gt;</description>
<pubDate>Mon, 01 Jan 2024 00:00:00 GMT</pubDate>
<enclosure url="https://cdn.example.com/a.jpg" type="image/jpeg"/>
</item>
<item><title></title><link>https://example.com/empty</link></item>
</channel></rss>"""

ATOM = """<?xml version="1.0"?>
<feed xmlns="http://www.w3.org/2005/Atom">
<entry>
<title>AI chip startup raises funds</title>
<link rel="alternate" href="https://www.theverge.com/story"/>
<summary>Technology coverage</summary>
<published>2024-02-02T00:00:00Z</published>
</entry>
</feed>"""


def test_rss_and_atom_parsing():
    rows = parse_feed(RSS)
    assert len(rows) == 1
    assert rows[0]["title"] == "Ransomware gang hits a hospital"
    assert rows[0]["description"] == "A ransomware note appeared."
    assert rows[0]["url"] == "https://example.com/story?utm_source=feed"
    assert rows[0]["image_url"].startswith("https://")
    assert parse_feed("<rss>") == []
    atom = parse_feed(ATOM)
    assert atom[0]["url"] == "https://www.theverge.com/story"
    assert atom[0]["published_at"] is not None


def test_gnews_integration(monkeypatch):
    monkeypatch.setattr("app.services.intel.gnews.settings.gnews_api_key", "test-key")

    def fake_fetch(url, **kwargs):
        assert kwargs["params"]["apikey"] == "test-key"
        assert kwargs["params"]["lang"] == "ar"
        body = b'{"articles":[{"title":"\\u062a\\u062d\\u0630\\u064a\\u0631 \\u0623\\u0645\\u0646\\u064a","description":"\\u062a\\u0641\\u0627\\u0635\\u064a\\u0644","url":"https://example.com/ar","publishedAt":"2024-03-01T00:00:00Z","source":{"name":"Source","url":"https://example.com"}}]}'
        return body, "application/json"

    monkeypatch.setattr("app.services.intel.gnews.fetch", fake_fetch)
    from app.services.intel.gnews import search

    rows = search("الأمن السيبراني", "ar")
    assert rows[0]["language"] == "ar"
    assert rows[0]["source_name"] == "Source"


def test_gnews_quota_and_missing_key(monkeypatch):
    from app.services.intel.gnews import GNewsError, search

    monkeypatch.setattr("app.services.intel.gnews.settings.gnews_api_key", "")
    with pytest.raises(GNewsError):
        search("cyber", "en")
    monkeypatch.setattr("app.services.intel.gnews.settings.gnews_api_key", "test-key")
    monkeypatch.setattr("app.services.intel.gnews.fetch", lambda *args, **kwargs: (b'{"errors":["request limit"]}', "application/json"))
    with pytest.raises(GNewsError) as caught:
        search("cyber", "en")
    assert caught.value.reason == "quota"


def test_hacker_news_integration(monkeypatch):
    payloads = {
        "https://hacker-news.firebaseio.com/v0/topstories.json": b"[11]",
        "https://hacker-news.firebaseio.com/v0/item/11.json": b'{"id":11,"type":"story","title":"Critical VPN vulnerability","url":"https://example.com/vpn","time":1700000000}',
    }
    monkeypatch.setattr("app.services.intel.hackernews.fetch", lambda url, **kwargs: (payloads[url], "application/json"))
    from app.services.intel.hackernews import stories

    rows = stories("top", 5)
    assert rows[0]["title"] == "Critical VPN vulnerability"
    assert rows[0]["source_name"] == "Hacker News"


def test_nvd_cvss_and_kev_and_epss():
    parsed = parse_cve(
        {
            "cve": {
                "id": "CVE-2024-12345",
                "published": "2024-01-01T00:00:00.000",
                "lastModified": "2024-01-02T00:00:00.000",
                "descriptions": [{"lang": "en", "value": "Example overflow"}],
                "metrics": {"cvssMetricV31": [{"cvssData": {"baseScore": 9.8, "baseSeverity": "CRITICAL"}}]},
            }
        }
    )
    assert parsed["cvss_score"] == 9.8
    assert parsed["cvss_severity"] == "CRITICAL"
    assert parse_cve({"cve": {"id": "not-a-cve"}}) is None
    kev = parse_catalog(
        {
            "vulnerabilities": [
                {
                    "cveID": "CVE-2024-12345",
                    "vendorProject": "Example",
                    "product": "Widget",
                    "vulnerabilityName": "Widget overflow",
                    "dateAdded": "2024-02-01",
                    "shortDescription": "Exploited in the wild",
                    "knownRansomwareCampaignUse": "Known",
                }
            ]
        }
    )
    assert kev[0]["ransomware_use"] == "Known"
    assert kev[0]["vendor"] == "Example"
    epss = parse_scores({"data": [{"cve": "CVE-2024-12345", "epss": "0.42", "percentile": "0.97"}, {"cve": "CVE-2024-1", "epss": "no"}]})
    assert epss["CVE-2024-12345"]["epss_score"] == 0.42
    assert "CVE-2024-1" not in epss


def test_language_classification_and_duplicates():
    assert detect_language("تحذير من تصيد") == "ar"
    assert detect_language("Security update for routers") == "en"
    assert classify("Ransomware crew demands payment", "") == "ransomware"
    assert classify("A new AI model launches", "", None) == "artificial_intelligence"
    assert classify("Weather today", "", None) is None
    assert cvss_severity(7.5) == "HIGH"
    assert cvss_severity(3.1) == "LOW"
    assert cvss_severity(None) == ""
    first = normalize_url("https://Example.com/a/?utm_source=x&id=1")
    second = normalize_url("https://example.com/a?id=1")
    assert first == second
    assert normalize_url("http://127.0.0.1/secret") is None
    assert fingerprint("Same Title!") == fingerprint("same title")


def test_news_rate_limit():
    from app.api.v1 import intel

    intel._HITS.clear()

    class User:
        id = "rate-user"

    class Principal:
        user = User()
        guest = None

    principal = Principal()
    for _ in range(60):
        intel._limit(principal)
    with pytest.raises(AppError) as caught:
        intel._limit(principal)
    assert caught.value.status_code == 429
    intel._HITS.clear()


def test_blocked_fetch():
    from app.services.intel.http import FetchError, fetch

    with pytest.raises(FetchError):
        fetch("http://127.0.0.1/feed")
    with pytest.raises(FetchError):
        fetch("https://example.com/feed")


def test_news_migration_revision():
    import importlib.util
    from pathlib import Path

    path = Path(__file__).resolve().parents[1] / "alembic" / "versions" / "002_news_intel.py"
    spec = importlib.util.spec_from_file_location("news_migration", path)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    assert module.revision == "002_news_intel"
    assert module.down_revision == "001_initial"
    assert callable(module.upgrade)


def test_tables_and_deduplication():
    from app.core.database import Base, SessionLocal, engine
    from app.models import ExternalNews
    from app.services.intel.store import duplicate_urls, save_article

    Base.metadata.create_all(bind=engine)
    db = SessionLocal()
    try:
        item = {"title": "Unique phishing report 9912", "description": "A phishing page", "url": "https://example.com/phishing-9912", "published_at": None}
        assert save_article(db, item, source_name="Example", source_url="https://example.com/feed", source_kind="cyber", default_category="cybersecurity")
        db.commit()
        again = {"title": "Unique phishing report 9912", "description": "Same story", "url": "https://other.example/phishing-9912", "published_at": None}
        assert save_article(db, again, source_name="Other", source_url="https://other.example", source_kind="cyber", default_category="cybersecurity") is False
        db.commit()
        assert duplicate_urls(db) == 0
        stored = db.query(ExternalNews).filter(ExternalNews.normalized_url == "https://example.com/phishing-9912").one()
        assert stored.category == "phishing"
        assert stored.original_language == "en"
        db.delete(stored)
        db.commit()
    finally:
        db.close()
