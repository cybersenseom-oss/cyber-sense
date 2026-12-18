# Phase 6 — Secure coding practices

## Layout (existing mapping)

The live tree already separates responsibilities. Names differ slightly from the master prompt:

| Prompt folder | Live location |
|---|---|
| `routers/` | `app/api/v1/` |
| `dependencies/` | `app/api/deps.py` |
| `database/` | `app/core/database.py` |
| `middleware/` | `app/middleware/` |
| `core/` `models/` `schemas/` `services/` | same |

No mass rename was done — imports and routers stay stable.

## Controls added

- **Restricted CORS** — `CORS_ORIGINS`; wildcard rejected when `DEBUG=false`
- **Security headers** — `nosniff`, `DENY` framing, `no-referrer`, Permissions-Policy, `Cache-Control: no-store` on `/api`, HSTS when `DEBUG=false`
- **Request IDs** — `X-Request-ID` accepted or generated; returned on responses; bound into structured logs
- **Structured logging** — JSON lines via `app.core.logging`; secret-looking extras redacted
- **Global exception handling** — `AppError`, validation (generic 422), unhandled → generic 500 (no stack to client)
- **Rate limiting** — in-process middleware; stricter window for auth/guest routes; OTP keeps DB IP counters
- **Debug off in production** — `settings.assert_safe()` (Phase 5)
- **No `eval` / `exec` / string-built SQL** — enforced by policy + `scripts/security_checks.sh`
- **Safer RSS XML** — `defusedxml` in `app/services/intel/rss.py`

## Tooling

```bash
cd backend
pip install -r requirements-dev.txt
./scripts/security_checks.sh
```

Uses **Ruff** and **Bandit**. Failures block the script.

## Rate-limit note

Limits are per API process memory. Multiple workers need a shared store before production scale-out. Disable for local load tests with `RATE_LIMIT_ENABLED=false`. Pytest disables the middleware limiter to avoid flaky 429s.
