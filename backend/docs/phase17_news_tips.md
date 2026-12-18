# Phase 17 — Cybersecurity news and tips

## Backend

| Surface | Path | Access |
|---|---|---|
| Security feed | `GET /api/v1/security-news` | Consented user or guest |
| Admin news CRUD | `POST/PATCH/DELETE /api/v1/security-news` | `users.update` + audit |
| Tips | `GET /api/v1/tips?language=` | Consented + per-principal rate limit |
| Tips CRUD | `POST/PATCH/DELETE /api/v1/tips` | `users.update` + audit |
| Intel sync | `POST /api/v1/intelligence/sync` | **Admin only** (`users.update`) |

External news uses allowlisted HTTPS sources, `defusedxml` for RSS, in-process TTL cache, and scheduled sync (`INTEL_SYNC_ENABLED`). Empty optional keys (e.g. GNews) skip that provider — never crash or invent clean results.

`ensure_default_tips()` seeds bilingual starter tips when `security_tips` is empty (called from `seed()`).

Admin news title length is capped at **200** characters (API + service aligned).

## Flutter

- **News** — `NewsScreen` + `IntelController` load `/security-news` with loading / empty / error (AR/EN, RTL).
- **Tips** — `TipsScreen` + `TipsController` load `/tips?language=`; offline/mock keeps local `sampleTips`; live mode shows empty/error from the API.
- **Admin CRUD** — `AdminContentScreen` at `/admin/home/content` (dashboard shortcut) uses `AdminContentController` for tips + administrator news create/update/delete via the existing APIs.
- Keys and OAuth secrets stay on the server.

## Docs

Broader intel sources: `news_intelligence.md`.

## Tests

```bash
cd backend && pytest tests/test_phase17_news_tips.py tests/test_phase9_rbac.py -q
cd .. && flutter test test/tips_catalog_test.dart test/admin_content_controller_test.dart
```
