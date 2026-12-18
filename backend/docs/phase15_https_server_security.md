# Phase 15 — HTTPS and server security

Production traffic terminates TLS at Nginx. FastAPI and Ollama stay on localhost. Local development keeps HTTP and a separate `.env`.

## Architecture

```
Internet → UFW (22/80/443) → Nginx (Let's Encrypt) → 127.0.0.1:8000 (uvicorn)
                                              ↘ 127.0.0.1:11434 (Ollama, optional)
```

Do not expose ports `8000`, `11434`, or `5432` publicly.

## Templates in this repo

Index: `deploy/README.md`.

| Path | Role |
|---|---|
| `deploy/nginx/cybersense.conf` | HTTP ACME + HTTPS reverse proxy + edge HSTS |
| `deploy/systemd/cybersense-api.service` | uvicorn on `127.0.0.1:8000` with `--proxy-headers` |
| `deploy/systemd/cybersense-gmail-revoke.{service,timer}` | Outbox revoke worker (enable after staging) |
| `deploy/systemd/cybersense-retention.{service,timer}` | Retention dry-run by default |
| `deploy/ufw/README.md` | Allow SSH / 80 / 443 only |
| `backend/.env.production.example` | Production placeholders (`DEBUG=false`, HTTPS redirect URI) |

Live `backend/.env` is operator-owned — copy templates onto the VPS; do not commit secrets.

## Ubuntu VPS checklist

1. Create a non-root deploy user and install PostgreSQL, Nginx, Certbot, UFW, **Python 3.12+**.
2. Apply UFW rules from `deploy/ufw/README.md`.
3. Place the app under `/opt/cybersense` (or equivalent). Create production `.env` from `.env.production.example`.
4. Run Alembic with the **owner** `DATABASE_URL`, then start the API with `APP_DATABASE_URL` only.
5. Install the systemd unit; confirm `ss -lntp | grep 8000` shows `127.0.0.1` only.
6. Bind Ollama to localhost (`OLLAMA_HOST=127.0.0.1`). Set `QWEN_BASE_URL=http://127.0.0.1:11434`.
7. Install Nginx site from `deploy/nginx/cybersense.conf` (`backend.cybersense.tech`).
8. Issue certificates: `sudo certbot --nginx -d backend.cybersense.tech`.
9. Confirm HTTP redirects to HTTPS and HSTS is present (Nginx edge + app when `DEBUG=false`).
10. Point Flutter release builds at HTTPS (below).

## Flutter production API URL

Local development (unchanged):

```bash
flutter run --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1
```

Production / release (HTTPS required for non-local hosts):

```bash
flutter build apk --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=https://backend.cybersense.tech/api/v1
```

`AppConfig.assertSafeApiBaseUrl()` allows HTTP only for `127.0.0.1`, `localhost`, and Android emulator `10.0.2.2`.

## App-level controls already in place

- HSTS header when `DEBUG=false` (`SecurityHeadersMiddleware`)
- OpenAPI `/docs` disabled when `DEBUG=false`
- Explicit `CORS_ORIGINS` (no `*`) when `DEBUG=false`
- Secrets via Settings only (Phase 5)

## Separation from local development

| Concern | Local | Production |
|---|---|---|
| Env file | `backend/.env` from `.env.example` | VPS file from `.env.production.example` |
| API bind | `uvicorn --reload` (dev) | systemd `127.0.0.1:8000` behind Nginx |
| TLS | HTTP on loopback | Let's Encrypt on 443 |
| Flutter | HTTP localhost dart-define | HTTPS public dart-define |
| Docs UI | `/docs` when `DEBUG=true` | Off |

## Tests

```bash
cd backend && pytest tests/test_phase15_https_server.py -q
cd .. && flutter test test/app_config_https_test.dart
```
