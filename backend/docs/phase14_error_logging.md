# Phase 14 — Error handling and logging

## Client-facing errors

Global handlers in `app/main.py`:

| Exception | Client body | Notes |
|---|---|---|
| `AppError` | `{code, message, …extra}` | Intentional API codes |
| `HTTPException` / Starlette | Generic `{code, message}` | Raw `detail` never echoed |
| `RequestValidationError` | `VALIDATION` | Field errors not returned |
| Unhandled `Exception` | `INTERNAL` | Stack stays in logs only |

All responses include `X-Request-ID`.

## Structured logs

`app/core/logging.py` emits JSON lines with:

- `ts`
- `level`
- `logger`
- `message`
- `request_id`
- `error_category` (when present)
- light context (`path`, `method`, `status_code`, …)

Secret-looking extra keys (`password`, `otp`, `token`, `jwt`, `api_key`, `email_body`, …) are replaced with `[redacted]`.

## Security events (stdout + DB)

| Event | Application log (`error_category`) | Persistence |
|---|---|---|
| Failed login | `FAILED_LOGIN` | `login_activities` |
| OTP verify fail | `OTP_FAILED` | `otp_security_events` + `audit_logs` |
| OTP lockout | `OTP_LOCKED` | same |
| Rate limit | `RATE_LIMITED` | middleware log only |
| Admin mutations | `ADMIN_ACTION` | `audit_logs` (+ tips/news/erase helpers) |
| Auth/OTP AppErrors | AppError `code` | warning-level handler log |

Never logged: passwords, OTP codes, JWTs, OAuth tokens, API keys, full email bodies, phone numbers in security stdout events.

## Tests

```bash
cd backend
pytest tests/test_phase14_error_logging.py -q
```
