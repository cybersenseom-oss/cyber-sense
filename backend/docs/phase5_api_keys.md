# Phase 5 — Secure API key management

## Goal

Load every secret from `backend/.env` through one Pydantic Settings module. Optional integrations stay optional. Missing keys must not crash startup and must not be reported as clean threat results.

## Module

- `backend/app/core/config.py` — single settings object (`settings`)
- Loaded with `python-dotenv` via `pydantic-settings`
- `backend/.env.example` — empty placeholders only
- `backend/.env` — gitignored; never commit real values

## Required vs optional

| Kind | Variables | Missing behaviour |
|---|---|---|
| Runtime DB | `APP_DATABASE_URL` | API refuses to start (no fallback to `DATABASE_URL`) |
| Alembic DB | `DATABASE_URL` | Owner role for migrations only |
| Auth | `JWT_SECRET`, `OTP_PEPPER` | Required when `DEBUG=false` (≥32 chars, not `dev-only*`) |
| Threat intel | `VIRUSTOTAL_API_KEY`, `GOOGLE_SAFE_BROWSING_API_KEY` / `SAFE_BROWSING_API_KEY`, `WHOIS_API_KEY` | Provider returns `unavailable` |
| Local model | `QWEN_BASE_URL` + `QWEN_MODEL_NAME` (aliases: `OLLAMA_BASE_URL`, `OLLAMA_MODEL`) | Qwen step skipped / unavailable |
| Gmail | `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GOOGLE_REDIRECT_URI`, `GMAIL_TOKEN_KEY` | `GMAIL_NOT_CONFIGURED` (503); partial config rejected when `DEBUG=false` |
| OTP delivery | GOWA / WhatsApp Meta credentials | Delivery fails closed when that provider is selected |

## Encryption key

- Use **`GMAIL_TOKEN_KEY`**: url-safe base64 of **32 raw bytes** for AES-GCM.
- **`FERNET_KEY` is not supported.** If present in the environment, startup fails with a clear message.
- Never put `GMAIL_TOKEN_KEY`, Google client secrets, or threat API keys in Flutter.

## Startup checks

`settings.assert_safe()` runs at import time from `app.main`.

When `DEBUG=false` it enforces:

- `APP_DATABASE_URL`
- Strong `JWT_SECRET` / `OTP_PEPPER`
- `EXPOSE_DEV_OTP=false`
- Explicit `CORS_ORIGINS` (no `*`)
- Provider credentials when `OTP_PROVIDER` is `gowa` or `whatsapp`
- All-or-nothing Gmail OAuth + valid `GMAIL_TOKEN_KEY`

At process startup the API logs optional integration names as `configured` / `unavailable` / `misconfigured` — never secret values.

## Flutter

Auth and guest tokens use secure storage only. API keys and OAuth secrets stay on the server.
