import base64
import os
from datetime import timedelta
from urllib.parse import parse_qs, urlparse

import pytest
from sqlalchemy import select

from app.core.config import settings
from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.models import GmailAccount, GmailScan, User
from app.services.accounts import now
from app.services.gmail.crypto import decrypt_text, encrypt_text
from app.services.gmail.oauth import READONLY_SCOPE, authorization_url, challenge_for, new_verifier
from app.services.gmail.parse import parse_message
from app.services.gmail.service import connect_url, disconnect, finish_callback, inbox, status_for, stored_scans

KEY = base64.urlsafe_b64encode(os.urandom(32)).decode()


@pytest.fixture()
def db():
    from tests.conftest import ensure_demo_seed

    Base.metadata.create_all(bind=engine)
    session = SessionLocal()
    ensure_demo_seed(session)
    try:
        yield session
    finally:
        session.close()


@pytest.fixture()
def gmail_settings(monkeypatch):
    monkeypatch.setattr(settings, "google_client_id", "client-id")
    monkeypatch.setattr(settings, "google_client_secret", "client-secret")
    monkeypatch.setattr(settings, "google_redirect_uri", "http://127.0.0.1:8000/api/v1/gmail/callback")
    monkeypatch.setattr(settings, "google_oauth_scopes", READONLY_SCOPE)
    monkeypatch.setattr(settings, "gmail_token_key", KEY)


def _user(db, email):
    return db.scalar(select(User).where(User.email == email))


def _cleanup(db, user_id):
    disconnect(db, _user(db, "user@cybersense.app") if False else db.get(User, user_id))


def test_token_exchange_failure_and_missing_configuration(db, gmail_settings, monkeypatch):
    class Response:
        status_code = 400

        def json(self):
            return {"error": "invalid_grant"}

    monkeypatch.setattr("app.services.gmail.oauth.httpx.post", lambda *args, **kwargs: Response())
    from app.services.gmail.oauth import exchange_code

    with pytest.raises(AppError) as revoked:
        exchange_code("code", "verifier")
    assert revoked.value.code == "GMAIL_REVOKED"
    monkeypatch.setattr(settings, "google_client_id", "")
    with pytest.raises(AppError) as missing:
        connect_url(db, _user(db, "user@cybersense.app"), reconnect=False)
    assert missing.value.code == "GMAIL_NOT_CONFIGURED"


def test_routes_are_registered():
    from app.main import app

    # FastAPI 0.167+ nests routers in _IncludedRouter; OpenAPI paths stay authoritative.
    paths = set(app.openapi()["paths"])
    assert "/api/v1/gmail/connect" in paths
    assert "/api/gmail/callback" in paths
    assert "/api/v1/gmail/disconnect" in paths


def test_token_encryption_roundtrip(gmail_settings):
    sealed = encrypt_text("refresh-token")
    assert sealed != "refresh-token"
    assert "refresh-token" not in sealed
    assert decrypt_text(sealed) == "refresh-token"


def test_authorization_url_is_readonly_and_uses_pkce(gmail_settings):
    verifier = new_verifier()
    url = authorization_url("state-value", verifier, prompt_consent=True)
    params = parse_qs(urlparse(url).query)
    assert params["response_type"] == ["code"]
    assert params["scope"] == [READONLY_SCOPE]
    assert params["code_challenge_method"] == ["S256"]
    assert params["access_type"] == ["offline"]
    assert params["include_granted_scopes"] == ["true"]
    assert params["prompt"] == ["consent"]
    assert params["redirect_uri"] == ["http://127.0.0.1:8000/api/v1/gmail/callback"]
    assert "client_secret" not in url
    assert params["code_challenge"] != [verifier]
    assert params["code_challenge"] == [challenge_for(verifier)]
    quiet = authorization_url("state-value", verifier, prompt_consent=False)
    assert "prompt=" not in quiet


def test_broader_scope_is_rejected(gmail_settings, monkeypatch):
    monkeypatch.setattr(settings, "google_oauth_scopes", "https://www.googleapis.com/auth/gmail.modify")
    with pytest.raises(AppError) as error:
        authorization_url("state", new_verifier(), prompt_consent=False)
    assert error.value.code == "GMAIL_SCOPE"


def test_state_is_single_use(db, gmail_settings, monkeypatch):
    user = _user(db, "user@cybersense.app")
    monkeypatch.setattr("app.services.gmail.service.exchange_code", lambda code, verifier: {"access_token": "access-1", "refresh_token": "refresh-1", "expires_in": 3600, "scope": READONLY_SCOPE})
    monkeypatch.setattr("app.services.gmail.service.profile", lambda token: {"emailAddress": "person@gmail.com"})
    url = connect_url(db, user, reconnect=True)
    state = parse_qs(urlparse(url).query)["state"][0]
    try:
        assert "connected" in finish_callback(db, state, "code-1", "").lower()
        again = finish_callback(db, state, "code-1", "")
        assert "no longer valid" in again.lower()
        assert "access-1" not in again and "refresh-1" not in again
        saved = db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id))
        assert saved.email_address == "person@gmail.com"
        assert saved.access_token_encrypted != "access-1"
    finally:
        disconnect(db, user)


def test_invalid_and_expired_state(db, gmail_settings):
    user = _user(db, "user@cybersense.app")
    assert "no longer valid" in finish_callback(db, "missing-state", "code", "").lower()
    url = connect_url(db, user, reconnect=False)
    state = parse_qs(urlparse(url).query)["state"][0]
    from app.services.gmail.oauth import state_hash
    from app.models import GmailOauthState

    row = db.scalar(select(GmailOauthState).where(GmailOauthState.state_hash == state_hash(state)))
    row.expires_at = now() - timedelta(minutes=1)
    db.commit()
    try:
        assert "no longer valid" in finish_callback(db, state, "code", "").lower()
    finally:
        disconnect(db, user)


def test_refresh_and_revoked_permission(db, gmail_settings, monkeypatch):
    user = _user(db, "user@cybersense.app")
    account = GmailAccount(
        user_id=user.id,
        email_address="person@gmail.com",
        access_token_encrypted=encrypt_text("old-access"),
        refresh_token_encrypted=encrypt_text("old-refresh"),
        token_expires_at=now() - timedelta(minutes=5),
        scopes=READONLY_SCOPE,
        status="connected",
    )
    db.add(account)
    db.commit()

    def refreshed(token):
        assert token == "old-refresh"
        return {"access_token": "new-access", "expires_in": 3600, "scope": READONLY_SCOPE}

    monkeypatch.setattr("app.services.gmail.service.refresh_access", refreshed)
    monkeypatch.setattr("app.services.gmail.service.list_messages", lambda *args, **kwargs: {"messages": [], "nextPageToken": "next-page"})
    try:
        page = inbox(db, user, page_token="", query="", limit=1)
        assert page["next_page_token"] == "next-page"
        db.refresh(account)
        assert decrypt_text(account.access_token_encrypted) == "new-access"
        monkeypatch.setattr("app.services.gmail.service.refresh_access", lambda token: (_ for _ in ()).throw(AppError("GMAIL_REVOKED", "revoked", 409)))
        account.token_expires_at = now() - timedelta(minutes=1)
        db.commit()
        with pytest.raises(AppError) as error:
            inbox(db, user, page_token="", query="", limit=1)
        assert error.value.code == "GMAIL_REVOKED"
        db.refresh(account)
        assert account.status == "revoked"
        assert account.refresh_token_encrypted is None
    finally:
        disconnect(db, user)


def test_message_parsing_ignores_attachment_bytes():
    payload = {
        "id": "m1",
        "payload": {
            "mimeType": "multipart/mixed",
            "headers": [
                {"name": "From", "value": "PayPal <attacker@evil.test>"},
                {"name": "Subject", "value": "Verify your account"},
                {"name": "Date", "value": "Thu, 10 Dec 2026 10:00:00 +0000"},
            ],
            "parts": [
                {"mimeType": "text/plain", "body": {"data": base64.urlsafe_b64encode(b"Open https://evil.test/login now").decode().rstrip("=")}},
                {"filename": "invoice.exe", "mimeType": "application/octet-stream", "body": {"size": 12, "data": "ignored-bytes"}},
            ],
        },
    }
    parsed = parse_message(payload)
    assert parsed["sender"].startswith("PayPal")
    assert parsed["spoof"] is True
    assert parsed["urls"] == ["https://evil.test/login"]
    assert parsed["attachments"][0]["dangerous"] is True
    assert "ignored-bytes" not in str(parsed["attachments"])


def test_one_weak_sign_is_not_malicious(monkeypatch):
    from app.services.gmail.analyze import analyze_message

    class Safe:
        findings = []
        risk_score = 8
        verdict = "Safe"
        providers = []

        def provider_rows(self):
            return [{"name": "virustotal", "status": "unavailable"}]

    monkeypatch.setattr("app.services.gmail.analyze.assess", lambda *args, **kwargs: Safe())
    result = analyze_message({"id": "m2", "sender": "A <a@b.test>", "subject": "Hello", "text": "Hello", "urls": [], "attachments": [{"filename": "note.exe", "dangerous": True}], "spoof": False, "received_at": None})
    assert result["verdict"] == "SUSPICIOUS"
    assert result["verdict"] != "MALICIOUS"
    assert result["risk_score"] == 25


def test_accounts_stay_separate_and_disconnect_deletes_tokens(db, gmail_settings, monkeypatch):
    owner = _user(db, "user@cybersense.app")
    other = _user(db, "admin@cybersense.app")
    revoked = []
    monkeypatch.setattr("app.services.gmail.service.revoke_token", lambda token: revoked.append(token))
    owner_account = GmailAccount(user_id=owner.id, email_address="owner@gmail.com", access_token_encrypted=encrypt_text("owner-access"), refresh_token_encrypted=encrypt_text("owner-refresh"), token_expires_at=now() + timedelta(hours=1), scopes=READONLY_SCOPE, status="connected")
    other_account = GmailAccount(user_id=other.id, email_address="other@gmail.com", access_token_encrypted=encrypt_text("other-access"), refresh_token_encrypted=encrypt_text("other-refresh"), token_expires_at=now() + timedelta(hours=1), scopes=READONLY_SCOPE, status="connected")
    db.add(owner_account)
    db.add(other_account)
    db.add(GmailScan(user_id=owner.id, gmail_message_id="owner-message", sender="A", subject="Owner", verdict="SAFE", recommendation="ok"))
    db.commit()
    try:
        assert stored_scans(db, other)["summary"]["total"] == 0
        assert status_for(db, other)["email"] == "other@gmail.com"
        disconnect(db, owner)
        assert status_for(db, owner)["connected"] is False
        assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == owner.id)) is None
        assert db.scalar(select(GmailScan).where(GmailScan.user_id == owner.id)) is None
        assert revoked == ["owner-refresh"]
        assert status_for(db, other)["email"] == "other@gmail.com"
    finally:
        disconnect(db, other)
