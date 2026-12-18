# Sensitive fields — live schema inventory

Source of truth: PostgreSQL schema at Alembic revision `009_gmail_revoke_outbox` (applied on the local owner database), cross-checked with `backend/app/models/entities.py`.

Older files under `database_design/` are **not** authoritative.

This document reflects Phase 4 erasure / audit / retention behaviour.

Legend for **protection**: plaintext | hashed | encrypted | identifier

---

## Account operations (Phase 4)

| Operation | Data impact |
|---|---|
| `is_active=false` / `is_banned=true` | Disable only; no data deletion |
| `deleted=true` (admin PATCH) | Soft delete marker + session revoke; **keeps** Gmail, OTP, scans, identity |
| `DELETE /users/me` / `POST /users/{id}/erase` | Full local erasure + anonymization; optional Gmail revoke outbox |

---

## users

| Field | PII / sensitive | On full erasure |
|---|---|---|
| full_name / email / phones | personal | Tombstoned (`Deleted User`, `erased.{id}@erased.invalid`, `+000` + hex) |
| password_hash | secret (Argon2id) | Replaced with discarded Argon2id hash |
| erasure_started_at / anonymized_at | operational | Set on erase |
| deleted_at | operational | Set on soft-delete or erase |

Tombstone phones are intentionally **invalid** for `normalize_phone` (including Oman rules).

---

## otp_verifications / otp_security_events

| Field | Notes |
|---|---|
| pending_payload | Cleared for rows with matching `user_id` on erase |
| otp_verifications.phone_e164 | Only rows with that `user_id` may be expired/cleared |
| otp_security_events | Phone + IP retained for abuse signals; **never deleted by phone alone** |

---

## gmail_* / gmail_revoke_outbox

| Field | Protection | On erase |
|---|---|---|
| gmail_accounts tokens | AES-GCM | Removed locally; ciphertext may move to outbox |
| gmail_scans sender/subject | plaintext | Deleted |
| gmail_oauth_states verifier | AES-GCM | Deleted |
| gmail_revoke_outbox.token_ciphertext | AES-GCM + AAD `revoke\|outbox\|user` | Wiped after success/TTL/max attempts |

---

## audit_logs

| Field | Policy |
|---|---|
| target_id (new OTP events) | Challenge id, **not** phone |
| metadata | Allow-listed keys only |
| Historical phone target_ids | Retained; not bulk-deleted |

---

## Retention

Adopted TTLs are in `retention_policy.md`. Apply deletes only when kill switch is OFF and `--apply` is used; kill switch defaults ON.

---

## Gaps closed in Phase 4

1. Soft delete no longer confused with full erasure (separate admin erase route).
2. Self-erase and admin-erase share one erasure service.
3. Gmail local tokens are removed on erase; revoke retry uses encrypted outbox.
4. New OTP audit rows no longer store phones in `target_id`.
