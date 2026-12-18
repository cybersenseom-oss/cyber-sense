# Audit privacy

## New writes

- OTP audit `target_id` is the **challenge UUID** (or empty), never a phone number.
- `metadata` is filtered through an allow-list: `purpose`, `version`, `error_category`, `counts`, `scans`, `source`, `result`.
- Passwords, OTP codes, JWTs, OAuth tokens, email bodies, phones, and raw emails must not appear in audit metadata.

## Historical rows

- Existing OTP audit rows that stored phones in `target_id` are **left unchanged**.
- They are not bulk-deleted and are not re-linked to current users by phone.
- Admin erase audit rows keep `actor_user_id` for accountability.

## Erasure audit

Action `account.erase` records categorical counts only (sessions revoked, scans deleted, outbox created flag, etc.).
