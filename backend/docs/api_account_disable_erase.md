# API: disable vs erase

## Disable / ban / soft-delete

`PATCH /api/v1/users/{user_id}`  
Permission: `users.update`

| Body field | Meaning |
|---|---|
| `is_active` | Enable/disable login. Data retained. |
| `is_banned` | Ban/unban. Data retained. |
| `deleted: true` | Soft-delete marker (`deleted_at`), disable, revoke sessions. **Not** full erasure. Gmail, OTP, and scans remain. |

## Self erase

`DELETE /api/v1/users/me`  
Authenticated user. Runs full local erasure (see `account_erasure.md`).

## Admin erase

`POST /api/v1/users/{user_id}/erase`  
Permission: `users.erase`

- Same guarantees as self erase
- Cannot erase self via this route
- Cannot erase another admin
- Idempotent after completion (`409 ALREADY_ERASED` on repeat admin call when already erased)

## Response

Erase routes return `204` with no body. Failures use the standard `AppError` envelope without secrets.
