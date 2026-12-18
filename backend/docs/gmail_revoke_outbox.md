# Gmail revoke outbox

## Why

Account erasure must invalidate local Gmail access immediately. Calling Google revoke after the DB commit can fail if the process stops. An in-memory token is not enough for retry.

## Design

Table `gmail_revoke_outbox` stores **AES-GCM ciphertext only** (same `GMAIL_TOKEN_KEY` as Gmail accounts).

Associated data (AAD):

```text
revoke|{outbox_id}|{user_id}
```

Decrypt fails if the outbox id, user id, or purpose context is altered.

## Erasure transaction

1. Lock `gmail_accounts`
2. Decrypt existing token (legacy blobs use no AAD)
3. Re-encrypt into outbox with AAD
4. Delete local gmail account, scans, and oauth states
5. Commit — local access is gone even if Google revoke has not run

Empty/unreadable tokens do not create an outbox row.

## Worker

```bash
cd backend
PYTHONPATH=. .venv/bin/python scripts/run_gmail_revoke_worker.py --limit 20
PYTHONPATH=. .venv/bin/python scripts/run_gmail_revoke_worker.py --loop --interval 30
```

Behaviour:

- Expire TTL-elapsed rows (wipe ciphertext)
- Reclaim stuck `in_progress` locks older than `GMAIL_REVOKE_LOCK_LEASE_MINUTES` (default 15) back to `pending` without bumping attempts
- `SELECT … FOR UPDATE SKIP LOCKED`
- `pending` → `in_progress`
- Short Google timeout
- Limited retries with exponential backoff
- Never restores tokens into `gmail_accounts`
- Wipes ciphertext on success, TTL expiry, or max attempts
- Logs **categories only** (never tokens)

Defaults (non-secret, also in `.env.example`):

- TTL 48 hours (clamped 24–72)
- Max attempts 5
- HTTP timeout 8 seconds
- Lock lease 15 minutes

Systemd oneshot + timer: `deploy/systemd/cybersense-gmail-revoke.{service,timer}`

## Staging / production revoke

Tests always mock Google HTTP. For a real revoke:

1. Use a dedicated staging Google OAuth client and test account
2. Erase that account so an outbox row is created
3. Run the worker once and confirm Google Account → Third-party access no longer lists the app
4. Only then enable the timer against production with monitoring on `pending` / `failed` / `expired` / stuck `in_progress` counts

## Failure

Google failure leaves the local account erased. After TTL/max attempts the ciphertext is wiped and `status` becomes `failed`/`expired`. The user may still need to revoke access in their Google Account settings.
