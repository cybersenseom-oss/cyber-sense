# Cyber News Intelligence

The news center collects public cybersecurity and technology items on the server. The Flutter app reads them from the existing `/api/v1` API. It does not call news providers directly and does not show sample articles as live news.

Schema for news/tips tables is applied with **Alembic** (not FastAPI `create_all`). Manual sync is admin-only: `POST /api/v1/intelligence/sync` requires `users.update` (Phase 17).

## Sources

RSS feeds that were checked and return XML:

- BleepingComputer: `https://www.bleepingcomputer.com/feed/`
- The Hacker News: `https://feeds.feedburner.com/TheHackersNews`
- Krebs on Security: `https://krebsonsecurity.com/feed/`
- SecurityWeek: `https://www.securityweek.com/feed/`
- CISA Advisories: `https://www.cisa.gov/cybersecurity-advisories/all.xml`
- TechCrunch: `https://techcrunch.com/feed/`
- The Verge: `https://www.theverge.com/rss/index.xml`
- Ars Technica: `https://feeds.arstechnica.com/arstechnica/index`
- MIT Technology Review: `https://www.technologyreview.com/feed/`
- البوابة العربية للأخبار التقنية: `https://aitnews.com/feed/`

Other providers:

- GNews search, only when `GNEWS_API_KEY` is set. Two searches per hour: English `cybersecurity` and Arabic `الأمن السيبراني`.
- Hacker News top and new stories. Stories with no matching security or technology keyword are skipped. No key.
- NVD CVE 2.0, latest page of 20. `NVD_API_KEY` is optional and sent as a header when set.
- CISA Known Exploited Vulnerabilities catalog.
- FIRST EPSS for stored CVE identifiers. A missing score leaves the CVE row in place. EPSS is a probability, not proof of an attack.

The server only requests these hosts. Article pages are not downloaded.

## Schedule

RSS every 15 minutes, GNews every 60 minutes, Hacker News every 30 minutes, NVD every 60 minutes, KEV every 6 hours, and EPSS every 24 hours. Jobs do not overlap. A failed provider is recorded on `intel_syncs` and does not stop the others. `POST /api/v1/intelligence/sync?source=rss` refreshes one source and waits at least two minutes between attempts.

## API

All routes require a consented user or guest and are limited to 60 requests a minute.

- `GET /api/v1/news?page=1&page_size=20&category=&language=ar&source=&severity=&q=&sort=newest&group=cyber`
- `GET /api/v1/news/latest`
- `GET /api/v1/news/search?q=ransomware`
- `GET /api/v1/news/sources`
- `GET /api/v1/news/categories`
- `GET /api/v1/news/{id}`
- `GET /api/v1/vulnerabilities`
- `GET /api/v1/vulnerabilities/search?q=CVE-2024`
- `GET /api/v1/vulnerabilities/kev`
- `GET /api/v1/vulnerabilities/{cveId}`
- `GET /api/v1/intelligence/statistics`
- `POST /api/v1/intelligence/sync?source=rss`

Example:

```json
{
  "items": [
    {
      "id": "5c1b0a4e-6e2d-4c1a-9d2e-0b6a7c8d9e0f",
      "title": "Ransomware gang hits a hospital",
      "description": "A ransomware note appeared.",
      "original_language": "en",
      "source_name": "BleepingComputer",
      "article_url": "https://www.bleepingcomputer.com/news/security/example/",
      "category": "ransomware",
      "severity": "high"
    }
  ],
  "page": 1,
  "page_size": 20,
  "total": 1
}
```

Titles and descriptions are stored as published. The app language chooses the reading language: Arabic when the app is Arabic, and English when the app is English. There is no language filter on the news page. A stored article in the other language is translated for reading and the original row is left unchanged. If translation is unavailable, the original text is shown. Technical terms such as CVE, CVSS, EPSS, and KEV stay in Latin letters.

## Environment

```
GNEWS_API_KEY=
NVD_API_KEY=
INTEL_SYNC_ENABLED=true
```

Do not put these keys in the Flutter app. An empty GNews key is reported as unconfigured. NVD still works without a key, within the public rate limit.

## Database

`security_news` stores administrator news (`id`, `title`, `content`, `created_by`, `created_at`, `updated_at`). Only an administrator can create, update, or delete those rows. `external_news` stores collected articles and is not editable through that CRUD. `security_vulnerabilities` stores CVE records. Existing `news_articles` and `vulnerabilities` rows are copied once into the new tables and are not deleted. Alembic revisions `002_news_intel` and `003_security_news` describe the tables. The running server creates them on startup.

`GET /api/security-news` and `GET /api/v1/security-news` return one feed. Query parameters are `source_type` (`all`, `admin`, `external`), `category`, `language` (`ar` or `en`, the reading language), `search`, `page`, `limit`, and `sort`. `language` does not remove articles. The query reads both news tables and does not update them.

## Tests

From `backend`:

```bash
./.venv/bin/python -m pytest tests/test_news_intel.py tests/test_security_news_feed.py -q
```

External providers are mocked. The Flutter filter and page-count checks are in `test/intel_query_test.dart`.

## Limits

GNews free tier is small, so technology queries are not sent every hour. Hacker News items without a keyword match are not stored. WHOIS, VirusTotal, Safe Browsing, and the risk score are unchanged. A clear news item is a report from its source, not a Cyber Sense verdict.
