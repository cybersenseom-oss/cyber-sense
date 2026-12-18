# Phase 9 — Role-based access control

## Roles

| Role | Permissions |
|---|---|
| `user` | `dashboard.view`, `profile.read`, `profile.update`, `activity.read`, `sessions.manage` |
| `admin` | all user permissions + `activity.read_all`, `users.read`, `users.update`, `users.erase` |

`users.erase` is admin-only (`ensure_erase_permission`). Soft-disable stays on `users.update`.

## Dependencies

| Dependency | Behaviour |
|---|---|
| `get_current` / `get_current_user` | JWT access token + live `user_sessions` row |
| `require(permission)` | 403 when the permission is missing |
| `require_admin` | 403 when role is not `admin` |
| Missing/expired/idle/revoked session | 401 |

## Session lifetime

- Access JWT: `ACCESS_TOKEN_MINUTES` (default 15)
- Absolute refresh window: `REFRESH_TOKEN_DAYS` (default 30)
- Idle timeout: `SESSION_IDLE_MINUTES` (default 10080 = 7 days). Checked on access and refresh; idle sessions are revoked then 401.

Logout and `DELETE /sessions` revoke the row. Refresh rotates the refresh token hash.

## Protected admin surfaces

- Users / stats / erase — `users.read` / `users.update` / `users.erase`
- Security news write — `users.update` (+ service assert)
- Security tips write — `users.update`
- Audit logs (`GET /api/v1/audit-logs`) — `activity.read_all`
- Administrative mutations write `audit_logs` (not a separate `admin_logs` table)

## Flutter routing

After login, `app_router.dart` sends admins to `/admin/home` and users to `/app/home`.

## Tests

```bash
./.venv/bin/python -m pytest tests/test_phase9_rbac.py tests/test_phase4_hardening.py -q
```
