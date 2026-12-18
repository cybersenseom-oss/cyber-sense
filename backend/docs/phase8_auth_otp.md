# Phase 8 — Secure authentication and OTP

## OTP policy (enforced server-side)

| Requirement | Default | Status |
|---|---|---|
| Length | 6 digits (`secrets.randbelow`) | Done |
| Validity | 60 seconds (`OTP_TTL_SECONDS`) | Done |
| Max wrong attempts | 3 (`OTP_MAX_ATTEMPTS`) | Done |
| Lockout | 15 minutes (`OTP_LOCKOUT_SECONDS=900`) | Done |
| Resend cooldown | 0 seconds (`OTP_RESEND_SECONDS`) | Done |
| Max successful resends | 3 (`OTP_MAX_RESENDS`) | Done |
| Resend window | rolling 15 minutes (`OTP_RESEND_WINDOW_SECONDS`) | Done |
| First delivery is `issued`, not a resend | `_issue_otp` / security events | Done |
| Successful resend invalidates previous code | supersede / replace hash | Done |
| Failed provider send does not consume a resend | `_send_or_rollback` | Done |
| Fourth resend in window rejected | `_reject_resend_limit` | Done |
| Counters survive refresh / API restart | PostgreSQL rows + locks | Done |
| Concurrent abuse | `SELECT … FOR UPDATE` on verify/resend | Done |

Codes are stored only as HMAC-SHA256 with `OTP_PEPPER`. Non-mock providers never return the plaintext code.

## Authentication sessions

- Access JWT + rotating refresh token
- `user_sessions` row required; logout/revocation checks that row
- Password hasher: Argon2id
- Erased / banned / inactive accounts cannot open or refresh a session

## Providers

Preserve `mock`, `gowa`, and Meta `whatsapp` integrations. Tests mock the sender and never send a real WhatsApp message.

## Tests

```bash
./.venv/bin/python -m pytest tests/test_otp_security.py tests/test_phase8_auth_otp.py tests/test_security.py -q
```

See also `docs/whatsapp_otp.md` for operator environment details.
