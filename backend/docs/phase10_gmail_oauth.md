# Phase 10 — Gmail OAuth 2.0

## Encryption note

The master prompt mentioned Fernet. Cyber Sense uses **AES-GCM** with `GMAIL_TOKEN_KEY` (32 raw bytes, url-safe base64). `FERNET_KEY` is rejected at startup. Do not switch ciphers.

## Implemented controls

| Item | Status |
|---|---|
| Authorization URL + PKCE S256 | Done |
| One-time hashed `state` (CSRF) | Done |
| Callback + code exchange | Done |
| AES-GCM token storage | Done |
| Access token refresh | Done |
| Disconnect + revoke / outbox | Done |
| Connection status | Done |
| Scope `gmail.readonly` only | Done |
| Reject send/modify/settings scopes | Done |
| List emails / fetch one / parse sender, headers, links | Done |
| Short body preview for local analysis (not persisted) | Done |
| Permission explanation before redirect | Done (`permissions` on connect + `/gmail/permissions`) |
| No Google password; secrets not in Flutter | Done |

## Manual verification (separate Google test account)

1. Configure `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, `GMAIL_TOKEN_KEY`, redirect URI.
2. Add the test Gmail as a Google Cloud test user.
3. Sign in to Cyber Sense → Account → Gmail. Read the on-screen read-only explanation.
4. Connect; approve only read-only on Google's consent screen.
5. Confirm `/gmail/status` shows connected email and `gmail.readonly`.
6. List emails; open one via `GET /gmail/emails/{id}`; confirm preview/links without storing the full body.
7. Scan a message; confirm VirusTotal/Safe Browsing receive URLs/domains only.
8. Disconnect; confirm local tokens are gone and revoke/outbox behaviour.

Automated tests mock Google HTTP. They do not perform a live revoke.

## Tests

```bash
./.venv/bin/python -m pytest tests/test_gmail_oauth.py tests/test_phase10_gmail.py -q
```
