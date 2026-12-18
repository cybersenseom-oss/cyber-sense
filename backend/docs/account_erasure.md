# Account erasure policy

## Operations

| Operation | API | Effect |
|---|---|---|
| Disable | `PATCH /users/{id}` `is_active=false` | Blocks login, revokes sessions, **keeps all data** |
| Ban | `PATCH /users/{id}` `is_banned=true` | Blocks login, revokes sessions, **keeps all data** |
| Soft delete | `PATCH /users/{id}` `deleted=true` | Sets `deleted_at`, disables, revokes sessions. **Does not** erase Gmail, OTP, scans, or identity |
| Self erase | `DELETE /users/me` | Full local erasure |
| Admin erase | `POST /users/{id}/erase` | Same guarantees as self erase; requires `users.erase`; cannot erase another admin |

## What full erasure removes or anonymizes

- All sessions revoked
- Password resets completed
- OTP rows linked by `user_id`: `pending_payload` cleared; active challenges expired
- `security_scans` for that user deleted
- Gmail account, scans, and OAuth states removed locally
- Optional encrypted revoke outbox row created for Google revocation retry
- Login activities for that `user_id` scrubbed (email/IP/device)
- User identity fields tombstoned (name/email/phone/password hash)
- Privacy acceptances retained for consent evidence
- `otp_security_events` **not** deleted or filtered by phone

## Idempotency

If `erasure_started_at` and `anonymized_at` are already set, a repeat erase returns success without side effects.

## Schema prerequisite

Erasure code expects Alembic revision `009_gmail_revoke_outbox` (outbox table + `erasure_started_at` / `anonymized_at`).

Local/owner database has been upgraded to `009_gmail_revoke_outbox`. Admin role includes `users.erase`. The app role `cybersense_app` has DML on `gmail_revoke_outbox`.
