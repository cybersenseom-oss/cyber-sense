# WhatsApp OTP verification

Cyber Sense sends a 6-digit code to the user's WhatsApp number before it opens a session. Login, registration, and password reset keep the same routes. The phone never creates the code, and the API never returns the code or its hash when the provider is not the local mock.

## Policy

These defaults are enforced on the server. UTC timestamps are the source of truth. Change them with environment variables if a deployment needs different values.

| Setting | Default | Variable |
|---|---|---|
| Code length | 6 digits | fixed |
| Code lifetime | 60 seconds | `OTP_TTL_SECONDS` |
| Wrong attempts | 3 | `OTP_MAX_ATTEMPTS` |
| Resend wait | 0 seconds | `OTP_RESEND_SECONDS` |
| Lockout | 15 minutes | `OTP_LOCKOUT_SECONDS` |
| Resends | 3 | `OTP_MAX_RESENDS` |
| Resend window | 15 minutes, rolling | `OTP_RESEND_WINDOW_SECONDS` |
| IP send limit | 30 per window | `OTP_IP_LIMIT` |

The first code in a flow is not a resend. Resend has no waiting period. Each later successful send counts as one resend inside the 15-minute window. An expired code does not start the lockout. The third wrong code pauses verification for 15 minutes. During that lockout, verification and resend are both refused, including from another request. The lockout timestamp and the resend history stay in PostgreSQL, so a page refresh or an API restart does not clear them or start the timers over.

## Environment

`OTP_PROVIDER` chooses the sender:

- `mock` keeps the code on the server and, when `DEBUG=true` and `EXPOSE_DEV_OTP=true`, returns it as `dev_code` for local development.
- `gowa` posts to the local GOWA gateway. Set `GOWA_BASE_URL`, `GOWA_USERNAME`, `GOWA_PASSWORD`, and optionally `GOWA_DEVICE_ID`.
- `whatsapp` uses the WhatsApp Cloud API. Set `WHATSAPP_TOKEN`, `WHATSAPP_PHONE_NUMBER_ID`, and the template name.

`OTP_PEPPER` is the HMAC key for the stored code hash. Do not commit the real value.

The message template is `GOWA_OTP_MESSAGE` and must contain `{code}`.

## Routes

- `POST /api/v1/auth/register`, `/auth/login`, and `/auth/forgot-password` send the first code and return `OTP_SENT`.
- `POST /api/v1/auth/resend-otp` returns `OTP_RESENT`.
- `POST /api/v1/auth/verify-otp` opens a session only after the code matches. Password reset returns a reset token instead.
- `GET /api/v1/auth/otp-status/{challenge_id}` returns the timers and remaining attempts.

Responses can include `remaining_attempts`, `remaining_lockout_seconds`, `remaining_resend_cooldown_seconds`, `remaining_resends`, and `otp_expires_in_seconds`.

Error codes: `INVALID_OTP`, `OTP_EXPIRED`, `OTP_LOCKED`, `RESEND_COOLDOWN`, `RESEND_LIMIT_REACHED`, `WHATSAPP_DELIVERY_FAILED`.

A failed WhatsApp send does not leave an active code and does not count as a resend.

## Database

Alembic revision `005_otp_security` adds `otp_verifications.status`, `otp_verifications.verified_at`, and `otp_security_events`. With `AUTO_CREATE_TABLES=true`, startup also adds those columns. The code itself is stored only as an HMAC-SHA256 hash.

## Tests

From `backend`, with the API's virtualenv:

```bash
./.venv/bin/python -m pytest tests/test_otp_security.py tests/test_security.py tests/test_guest_privacy.py -q
```

The OTP tests use a fake clock and a fake WhatsApp sender. They do not send a real message.
