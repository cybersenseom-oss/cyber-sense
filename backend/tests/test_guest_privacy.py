import secrets
from datetime import timedelta

from fastapi.testclient import TestClient

from app.core.database import SessionLocal
from app.core.security import access_token, hash_password, hash_token
from app.main import app
from app.models import PrivacyAcceptance, Role, SecurityScan, User, UserRole, UserSession
from app.services.accounts import now


def _auth_header(token: str, scheme: str = "Guest") -> dict:
    return {"Authorization": f"{scheme} {token}"}


def test_guest_must_consent_before_scan_and_cannot_read_another_guest():
    client = TestClient(app)
    first = client.post("/api/v1/guest/sessions")
    assert first.status_code == 200, first.text
    token = first.json()["token"]
    assert first.json()["privacy_accepted"] is False
    assert "token_hash" not in first.json()

    blocked = client.post("/api/v1/scans/link", headers=_auth_header(token), json={"content": "https://example.com"})
    assert blocked.status_code == 403
    assert blocked.json()["detail"]["code"] == "CONSENT_REQUIRED"

    accepted = client.post("/api/v1/guest/sessions/privacy", headers=_auth_header(token), json={"accepted": True})
    assert accepted.status_code == 200
    assert accepted.json()["privacy_accepted"] is True

    scanned = client.post("/api/v1/scans/link", headers=_auth_header(token), json={"content": "https://example.com"})
    assert scanned.status_code == 200, scanned.text
    scan_id = scanned.json()["id"]
    assert scanned.json()["verdict"] in {"Safe", "Suspicious", "Malicious", "Unknown"}

    second = client.post("/api/v1/guest/sessions")
    other = second.json()["token"]
    client.post("/api/v1/guest/sessions/privacy", headers=_auth_header(other), json={"accepted": True})
    hidden = client.get(f"/api/v1/scans/{scan_id}", headers=_auth_header(other))
    assert hidden.status_code == 404

    admin = client.get("/api/v1/admin/policies", headers=_auth_header(token))
    assert admin.status_code == 401

    ended = client.post("/api/v1/guest/sessions/end", headers=_auth_header(token))
    assert ended.status_code == 200
    reused = client.get("/api/v1/guest/sessions/me", headers=_auth_header(token))
    assert reused.status_code == 401
    listed = client.get("/api/v1/scans", headers=_auth_header(token))
    assert listed.status_code == 401


def test_guest_decline_does_not_store_acceptance():
    client = TestClient(app)
    started = client.post("/api/v1/guest/sessions")
    token = started.json()["token"]
    declined = client.post("/api/v1/guest/sessions/decline", headers=_auth_header(token))
    assert declined.status_code == 200
    assert declined.json()["privacy_accepted"] is False
    db = SessionLocal()
    try:
        from app.models import GuestSession

        guest = db.query(GuestSession).filter(GuestSession.token_hash == hash_token(token)).one()
        accepted = db.query(PrivacyAcceptance).filter(PrivacyAcceptance.guest_session_id == guest.id, PrivacyAcceptance.accepted.is_(True)).count()
        assert accepted == 0
        assert guest.status == "declined"
    finally:
        db.close()
    again = client.post("/api/v1/scans/email", headers=_auth_header(token), json={"content": "hello"})
    assert again.status_code == 401


def test_registered_user_without_consent_cannot_scan():
    suffix = f"{secrets.randbelow(90000000) + 10000000}"
    db = SessionLocal()
    user_id = None
    try:
        user = User(
            full_name="Consent Check",
            email=f"consent{suffix}@example.com",
            country_code="+968",
            phone_national=suffix,
            phone_e164=f"+968{suffix}",
            password_hash=hash_password("User#2026"),
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        db.add(user)
        db.flush()
        user_id = user.id
        role = db.query(Role).filter(Role.name == "user").one()
        db.add(UserRole(user_id=user.id, role_id=role.id))
        session = UserSession(
            user_id=user.id,
            refresh_token_hash=hash_token(secrets.token_urlsafe(24)),
            last_used_at=now(),
            expires_at=now() + timedelta(days=1),
        )
        db.add(session)
        db.commit()
        token = access_token(user.id, session.id, "user")
        client = TestClient(app)
        blocked = client.post("/api/v1/scans/link", headers=_auth_header(token, "Bearer"), json={"content": "https://example.com"})
        assert blocked.status_code == 403
        accepted = client.post("/api/v1/users/me/privacy", headers=_auth_header(token, "Bearer"))
        assert accepted.status_code == 200, accepted.text
        allowed = client.post("/api/v1/scans/link", headers=_auth_header(token, "Bearer"), json={"content": "https://example.com"})
        assert allowed.status_code == 200, allowed.text
    finally:
        if user_id is not None:
            db.query(SecurityScan).filter(SecurityScan.user_id == user_id).delete()
            db.query(PrivacyAcceptance).filter(PrivacyAcceptance.user_id == user_id).delete()
            db.query(UserSession).filter(UserSession.user_id == user_id).delete()
            db.query(UserRole).filter(UserRole.user_id == user_id).delete()
            db.query(User).filter(User.id == user_id).delete()
            db.commit()
        db.close()
