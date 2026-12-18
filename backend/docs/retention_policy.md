# Retention policy

## Status

TTLs below are **adopted** operational policy in `backend/app/services/retention.py`.

Live DELETE still requires **both**:

1. `RETENTION_KILL_SWITCH=false` in the environment (defaults remain `true`)
2. Explicit apply: `scripts/run_retention.py --apply` (or `apply_deletes` under the advisory lock)

Default CLI and systemd timer run **dry-run only**.

## Adopted TTLs (apply allowlist)

| Table | TTL | Clock start |
|---|---|---|
| user_sessions | 7 days | revoke time or expire time (includes never-revoked expired) |
| gmail_oauth_states | 24 hours | after expire/use |
| password_resets | 7 days | after expire/complete |
| otp_verifications | 7 days | inactive status + created_at |
| otp_security_events | 90 days | created_at (age only — never by phone) |
| login_activities | 90 days | created_at |
| security_scans / gmail_scans | 90 days | created_at / scanned_at |
| privacy_acceptances | 12 months | accepted_at |

## Preview-only (never deleted by retention)

| Table | Why |
|---|---|
| audit_logs | Compliance trail — counted only |
| users (cooling) | Erase path already anonymizes in-txn |

## Safety rules

- Active sessions and active OTP challenges are never candidates
- OTP security events are never filtered by phone ownership
- Advisory lock prevents overlapping jobs
- Logs contain table names and counts, not PII
- Batched ORM deletes only (no string-built SQL)

## Ops enablement

1. Run dry-run in staging: `PYTHONPATH=. .venv/bin/python scripts/run_retention.py`
2. Take a DB backup
3. Set `RETENTION_KILL_SWITCH=false` in staging `.env` only
4. Apply once: `PYTHONPATH=. .venv/bin/python scripts/run_retention.py --apply`
5. Verify counts / app behaviour
6. Production: same sequence with separate written approval; keep kill switch `true` until then

Systemd templates: `deploy/systemd/cybersense-retention.{service,timer}` (dry-run by default).
