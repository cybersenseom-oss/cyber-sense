# Gmail read-only authorization

Cyber Sense can read a user's own Gmail messages after that user approves Google's consent screen. The app never asks for a Gmail password. Login to Cyber Sense stays the existing email and WhatsApp code flow.

The Gmail scope is only `https://www.googleapis.com/auth/gmail.readonly`. The server rejects send, delete, modify, and settings scopes. `gmail.readonly` is a restricted Google scope. A public app that stores Gmail data may need Google's OAuth verification and extra security review. This project is for a university test, so add the test Google accounts on the consent screen and keep the app in testing mode until that review exists.

## Google Cloud

1. Open [Google Cloud Console](https://console.cloud.google.com/) and create a project.
2. Enable the Gmail API for that project.
3. Configure the OAuth consent screen. Choose External only if people outside the university organization must connect. Add the scope `https://www.googleapis.com/auth/gmail.readonly`.
4. Add the university test Gmail addresses under Test users while the app is in testing.
5. Create an OAuth client of type Web application.
6. Add this authorized redirect URI exactly: `http://127.0.0.1:8000/api/v1/gmail/callback`. The same callback is also mounted at `http://127.0.0.1:8000/api/gmail/callback` if you register that URI instead. Cyber Sense listens on port 8000, not 5000.
7. Copy the client id and client secret into `backend/.env`. Do not commit that file.

## Environment

Add these to `backend/.env`. Do not put them in the Flutter app.

```
GOOGLE_CLIENT_ID=
GOOGLE_CLIENT_SECRET=
GOOGLE_REDIRECT_URI=http://127.0.0.1:8000/api/v1/gmail/callback
GOOGLE_OAUTH_SCOPES=https://www.googleapis.com/auth/gmail.readonly
GMAIL_TOKEN_KEY=
```

Create the token key locally:

```bash
python -c "import os,base64; print(base64.urlsafe_b64encode(os.urandom(32)).decode())"
```

The key stays outside the database. Refresh tokens and access tokens are encrypted with AES-256-GCM before they are saved. API responses never include them.

## Run locally

Start the API from `backend` as usual. Sign in to Cyber Sense, open Account, then Gmail, and tap Connect Gmail Securely. The phone opens Google's consent page. After approval, Google returns to the API and the API shows a short page telling you to return to the app. Refresh the Gmail page to see the connected address.

Scan recent messages reads a few messages, scores them with the existing email check, and asks VirusTotal, Safe Browsing, and WHOIS about a link host when a link is present. The message text is not sent to those services, and Cyber Sense does not open the link or download attachments.

Disconnect revokes the Google token when possible and deletes the saved credentials and scan summaries for that user only.

## Routes

- `GET /api/v1/gmail/connect` starts authorization. A JSON client receives `authorization_url` plus a `permissions` explanation before opening Google. A browser is redirected to Google.
- `GET /api/v1/gmail/permissions` returns the same read-only permission explanation without starting OAuth.
- `GET /api/v1/gmail/callback` checks the one-time state, exchanges the code, and saves the connection.
- `GET /api/v1/gmail/status` reports connection, address, scope, last sync, and whether the access token is due for refresh.
- `GET /api/v1/gmail/emails` lists message metadata. Unscanned messages have `scanned: false` and no verdict.
- `GET /api/v1/gmail/emails/{message_id}` fetches one message (sender, headers, links, short preview). The full body is not stored.
- `POST /api/v1/gmail/scan` scores up to three messages.
- `POST /api/v1/gmail/disconnect` revokes and deletes the connection.

The same paths exist under `/api/gmail`.

## Limits

Without `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET`, and `GMAIL_TOKEN_KEY`, connect fails and does not pretend Gmail is connected. Google may omit a refresh token unless consent is shown. The first connection and an explicit reconnect ask for consent. A revoked grant must be connected again. Full message bodies are not stored. A safe result means the check found no strong phishing signs. It is not a guarantee.
