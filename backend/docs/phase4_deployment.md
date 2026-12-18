# Phase 4 deployment readiness

## Schema gate

API startup calls `check_schema_compatibility`. If `users.erasure_started_at`, `users.anonymized_at`, or `gmail_revoke_outbox` are missing — or Alembic is still on a known revision before `009_gmail_revoke_outbox` — startup fails with a safe operator message (no DSN/password).

## Production rollout order (ops, separate approval)

1. Backup the production database.
2. Apply Alembic `009_gmail_revoke_outbox` with the **owner** `DATABASE_URL` role only.
3. Grant DML on `gmail_revoke_outbox` to `cybersense_app` if default privileges did not cover it.
4. Ensure admin role has `users.erase` (`seed` / `ensure_erase_permission`) — do not grant it to `user`.
5. Restart API processes using `APP_DATABASE_URL`.
6. Confirm `/api/v1` health and that startup no longer raises schema errors.
7. Enable `cybersense-gmail-revoke.timer` after staging revoke succeeds (see below).
8. Retention: keep `RETENTION_KILL_SWITCH=true` until staging `--apply` is verified; dry-run timer is safe to enable anytime.

## What this environment already has

The local owner database used during Phase 4 closing is at revision `009_gmail_revoke_outbox`, passes schema compatibility, and admin has `users.erase`. That does **not** replace a controlled production migration checklist above for any other environment still on `008`.

## Closing checklist status

| Item | Status |
|---|---|
| Schema compatibility gate at API startup | Done |
| Isolated CI pytest (`cybersense_ci`) | Done |
| Migration 009 round-trip on isolated DB | Done |
| Backend suite green on isolated schema | Done |
| Flutter secure storage + erase/disable copy + mock erase flows | Done |
| Retention apply path (kill switch OFF + `--apply`) | Done — default kill switch still ON |
| Gmail revoke worker (reclaim + loop + systemd timer) | Done — enable timer after staging |
| Real Google revoke against production tokens | Manual ops only |

## Gmail integration test (manual, separate account)

1. Use a dedicated Google Cloud OAuth client and a throwaway Gmail account.
2. Connect Gmail in a non-production app environment.
3. Trigger account erase.
4. Confirm `gmail_accounts` row is gone and an outbox row exists with ciphertext only.
5. Run the worker once; confirm Google token revoke succeeds and ciphertext is wiped.
6. Confirm Google Account → Third-party access no longer lists the app (or shows revoked).

Do not claim a real Google revoke test passed unless those steps were executed.

## Retention apply (staging first)

See `retention_policy.md`. Never flip the production kill switch without a backup and a successful staging `--apply`.
