# Password policy

New passwords are checked in one place: `validate_password` in `backend/app/core/security.py`. Registration, password change, password reset, and the demo-account seed all call it. The Flutter checklist uses the same character rules.

Signing in does not use this check. An existing account can still sign in with the password that was stored before this policy.

## Rules

A new password must be 9 to 16 characters and include all of the following:

- One English uppercase letter, `A-Z`.
- One English lowercase letter, `a-z`.
- One digit, `0-9`.
- One allowed symbol from `~ * ! @ # $ % _ + ? . : ; { }`.

Anything else is rejected. That includes a shorter or longer password, a missing character class, a symbol outside the list, a space or other whitespace, and a letter that is not English `A-Z` or `a-z`.

The API returns `VALIDATION` and a short policy message. The submitted password is not included in that message, and it is not written to the logs.

## Storage

Passwords are hashed with Argon2id through `argon2-cffi`'s `PasswordHasher` before they are saved. The database column is `password_hash`. Account responses use `UserPublic`, which has no password and no hash. Existing Argon2id hashes stay valid; this change does not make current users reset their passwords.

The on-device preview stores a one-way hash and applies the same accept/reject rules. The API is the store used when the app is pointed at the backend.

## Screens

The signup, reset-password, and change-password forms show the five requirements under the new-password field. Each row is red until it is met, then green. The field stays hidden until the eye button is used. The confirm field must match. The login field only checks that a password was entered.
