"""Admin control panel: RBAC, CRUD, password reset, audit, last-admin guard."""

from __future__ import annotations

import secrets
from datetime import timedelta

import pytest
from fastapi.testclient import TestClient
from sqlalchemy import select

from app.core.database import SessionLocal
from app.core.errors import AppError
from app.core.security import access_token, hash_password, hash_token, verify_password
from app.main import app
from app.models import AuditLog, LoginActivity, OtpSecurityEvent, OtpVerification, User, UserRole, UserSession
from app.services.accounts import AccountService, now, seed
from app.services.otp_provider import MockOtpSender
from tests.conftest import ensure_demo_seed


def _phone() -> str:
    return f"7{secrets.randbelow(10_000_000):07d}"


def _bearer(token: str) -> dict:
    return {"Authorization": f"Bearer {token}"}


def _session_token(db, user: User, role: str) -> str:
    session = UserSession(
        user_id=user.id,
        refresh_token_hash=hash_token(secrets.token_urlsafe(24)),
        device_name="pytest-cp",
        ip_address="127.0.0.1",
        last_used_at=now(),
        expires_at=now() + timedelta(days=1),
    )
    db.add(session)
    db.commit()
    db.refresh(session)
    return access_token(user.id, session.id, role)


def _seeded(db):
    ensure_demo_seed(db)
    seed(db)
    db.commit()
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    user = db.scalar(select(User).where(User.email == "user@cybersense.app"))
    assert admin is not None and user is not None
    return admin, user


def test_unauthenticated_admin_routes_are_401():
    client = TestClient(app)
    assert client.get("/api/v1/users").status_code == 401
    assert client.get("/api/v1/users/stats").status_code == 401
    assert client.get("/api/v1/admin/session").status_code == 401
    assert client.get("/api/v1/audit-logs").status_code == 401


def test_ordinary_user_cannot_open_admin_api():
    db = SessionLocal()
    try:
        _, user = _seeded(db)
        token = _session_token(db, user, "user")
        client = TestClient(app)
        headers = _bearer(token)
        assert client.get("/api/v1/admin/session", headers=headers).status_code == 403
        assert client.get("/api/v1/users", headers=headers).status_code == 403
        assert client.get("/api/v1/users/stats", headers=headers).status_code == 403
        assert client.post(
            "/api/v1/users",
            headers=headers,
            json={
                "full_name": "Blocked User",
                "email": f"blocked{secrets.randbelow(99999)}@example.com",
                "country_code": "+968",
                "phone": _phone(),
                "password": "Panel#2026",
            },
        ).status_code == 403
        assert client.get("/api/v1/audit-logs", headers=headers).status_code == 403
    finally:
        db.close()


def test_admin_stats_list_create_get_update_and_password_reset():
    db = SessionLocal()
    created_id = None
    try:
        admin, user = _seeded(db)
        token = _session_token(db, admin, "admin")
        headers = _bearer(token)
        client = TestClient(app)

        session = client.get("/api/v1/admin/session", headers=headers)
        assert session.status_code == 200, session.text
        assert session.json()["role"] == "admin"
        assert "password" not in session.json()
        assert "password_hash" not in session.json()

        stats = client.get("/api/v1/users/stats", headers=headers)
        assert stats.status_code == 200, stats.text
        body = stats.json()
        assert body["total"] >= 1
        assert "verified" in body and "unverified" in body and "new_7d" in body

        listed = client.get("/api/v1/users", headers=headers, params={"page": 1, "page_size": 20, "q": "admin@"})
        assert listed.status_code == 200, listed.text
        assert listed.json()["total"] >= 1
        assert listed.json()["page"] == 1
        assert all("password_hash" not in item and "password" not in item for item in listed.json()["items"])

        phone = _phone()
        email = f"cp{secrets.randbelow(1_000_000)}@example.com"
        created = client.post(
            "/api/v1/users",
            headers=headers,
            json={
                "full_name": "Control Panel User",
                "email": email,
                "country_code": "+968",
                "phone": phone,
                "password": "Panel#2026",
                "role": "admin",
            },
        )
        assert created.status_code == 201, created.text
        payload = created.json()
        created_id = payload["id"]
        assert payload["role"] == "user"
        assert payload["is_verified"] is True
        assert payload["email"] == email
        assert "password" not in payload

        duplicate = client.post(
            "/api/v1/users",
            headers=headers,
            json={
                "full_name": "Control Panel User",
                "email": email,
                "country_code": "+968",
                "phone": _phone(),
                "password": "Panel#2026",
            },
        )
        assert duplicate.status_code == 409

        fetched = client.get(f"/api/v1/users/{created_id}", headers=headers)
        assert fetched.status_code == 200
        assert fetched.json()["full_name"] == "Control Panel User"

        updated = client.patch(
            f"/api/v1/users/{created_id}",
            headers=headers,
            json={"full_name": "Renamed Panel User", "email": f"renamed{secrets.randbelow(1_000_000)}@example.com"},
        )
        assert updated.status_code == 200, updated.text
        assert updated.json()["full_name"] == "Renamed Panel User"

        phone_update = client.patch(
            f"/api/v1/users/{created_id}",
            headers=headers,
            json={"country_code": "+968", "phone": _phone()},
        )
        assert phone_update.status_code == 200, phone_update.text

        weak = client.post(
            f"/api/v1/users/{created_id}/reset-password",
            headers=headers,
            json={"new_password": "short"},
        )
        assert weak.status_code == 422

        reset = client.post(
            f"/api/v1/users/{created_id}/reset-password",
            headers=headers,
            json={"new_password": "Reset#2026x"},
        )
        assert reset.status_code == 204, reset.text
        db.expire_all()
        stored = db.get(User, created_id)
        assert stored is not None
        assert verify_password("Reset#2026x", stored.password_hash)
        assert stored.password_hash.startswith("$argon2id$")
        sessions = list(db.scalars(select(UserSession).where(UserSession.user_id == stored.id, UserSession.revoked_at.is_(None))))
        assert sessions == []

        peer_admin = client.post(
            f"/api/v1/users/{admin.id}/reset-password",
            headers=headers,
            json={"new_password": "Reset#2026x"},
        )
        assert peer_admin.status_code == 403

        logs = client.get("/api/v1/audit-logs", headers=headers, params={"q": "user.create", "page": 1, "page_size": 20})
        assert logs.status_code == 200, logs.text
        assert logs.json()["total"] >= 1
        assert any(item["action"] == "user.create" for item in logs.json()["items"])
        assert all("password" not in str(item.get("metadata") or {}) for item in logs.json()["items"])

        deleted = client.patch(f"/api/v1/users/{created_id}", headers=headers, json={"deleted": True})
        assert deleted.status_code == 200, deleted.text
        missing = client.get(f"/api/v1/users/{created_id}", headers=headers)
        assert missing.status_code == 404

        self_ban = client.patch(f"/api/v1/users/{admin.id}", headers=headers, json={"is_banned": True})
        assert self_ban.status_code == 403

        user_token = _session_token(db, user, "user")
        user_get = client.get(f"/api/v1/users/{user.id}", headers=_bearer(user_token))
        assert user_get.status_code == 403
    finally:
        if created_id is not None:
            db.query(AuditLog).filter(AuditLog.target_id == str(created_id)).delete()
            db.query(UserRole).filter(UserRole.user_id == created_id).delete()
            db.query(UserSession).filter(UserSession.user_id == created_id).delete()
            target = db.get(User, created_id)
            if target is not None:
                db.delete(target)
            db.commit()
        db.close()


def test_admin_cannot_change_own_access_and_can_manage_another_user_role():
    db = SessionLocal()
    extra_id = None
    try:
        admin, _ = _seeded(db)
        token = _session_token(db, admin, "admin")
        client = TestClient(app)
        blocked = client.patch(
            f"/api/v1/users/{admin.id}",
            headers=_bearer(token),
            json={"role": "user"},
        )
        assert blocked.status_code == 403

        phone = _phone()
        extra = User(
            full_name="Second Admin",
            email=f"second{secrets.randbelow(1_000_000)}@example.com",
            country_code="+968",
            phone_national=phone,
            phone_e164=f"+968{phone}",
            password_hash=admin.password_hash,
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        db.add(extra)
        db.flush()
        extra_id = extra.id
        from app.services.accounts import AccountService
        from app.services.otp_provider import MockOtpSender

        AccountService(db, MockOtpSender())._set_role(extra, "user")
        db.commit()

        promoted = client.patch(
            f"/api/v1/users/{extra_id}",
            headers=_bearer(token),
            json={"role": "admin"},
        )
        assert promoted.status_code == 200, promoted.text
        assert promoted.json()["role"] == "admin"

        demote_extra = client.patch(
            f"/api/v1/users/{extra_id}",
            headers=_bearer(token),
            json={"role": "user"},
        )
        assert demote_extra.status_code == 200, demote_extra.text
        assert demote_extra.json()["role"] == "user"
    finally:
        if extra_id is not None:
            db.query(UserRole).filter(UserRole.user_id == extra_id).delete()
            db.query(UserSession).filter(UserSession.user_id == extra_id).delete()
            extra = db.get(User, extra_id)
            if extra is not None:
                db.delete(extra)
            db.commit()
        db.close()


def test_jwt_role_claim_is_not_trusted():
    db = SessionLocal()
    try:
        _, user = _seeded(db)
        forged = _session_token(db, user, "admin")
        client = TestClient(app)
        headers = _bearer(forged)
        assert client.get("/api/v1/admin/session", headers=headers).status_code == 403
        assert client.get("/api/v1/users", headers=headers).status_code == 403
        assert client.get("/api/v1/users/stats", headers=headers).status_code == 403
    finally:
        db.close()


def test_last_active_admin_cannot_be_removed():
    db = SessionLocal()
    extra_id = None
    try:
        admin, _ = _seeded(db)
        phone = _phone()
        extra = User(
            full_name="Guard Admin",
            email=f"guard{secrets.randbelow(1_000_000)}@example.com",
            country_code="+968",
            phone_national=phone,
            phone_e164=f"+968{phone}",
            password_hash=admin.password_hash,
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        db.add(extra)
        db.flush()
        extra_id = extra.id
        svc = AccountService(db, MockOtpSender())
        svc._set_role(extra, "admin")
        db.commit()
        svc._active_admin_count = lambda: 1  # type: ignore[method-assign]
        with pytest.raises(AppError) as blocked:
            svc.update_user(admin, extra_id, role="user", is_active=None, is_banned=None, deleted=False)
        assert blocked.value.status_code == 403
        db.expire_all()
        still = db.get(User, extra_id)
        assert still is not None
        assert still.deleted_at is None
    finally:
        if extra_id is not None:
            db.query(UserRole).filter(UserRole.user_id == extra_id).delete()
            extra = db.get(User, extra_id)
            if extra is not None:
                db.delete(extra)
            db.commit()
        db.close()


def test_duplicate_phone_and_email_and_missing_user():
    db = SessionLocal()
    created_id = None
    try:
        admin, user = _seeded(db)
        token = _session_token(db, admin, "admin")
        headers = _bearer(token)
        client = TestClient(app)
        phone = _phone()
        email = f"dup{secrets.randbelow(1_000_000)}@example.com"
        created = client.post(
            "/api/v1/users",
            headers=headers,
            json={
                "full_name": "Dup User",
                "email": email,
                "country_code": "+968",
                "phone": phone,
                "password": "Panel#2026",
            },
        )
        assert created.status_code == 201, created.text
        created_id = created.json()["id"]
        phone_dup = client.post(
            "/api/v1/users",
            headers=headers,
            json={
                "full_name": "Dup Phone",
                "email": f"other{secrets.randbelow(1_000_000)}@example.com",
                "country_code": "+968",
                "phone": phone,
                "password": "Panel#2026",
            },
        )
        assert phone_dup.status_code == 409
        email_dup = client.patch(
            f"/api/v1/users/{created_id}",
            headers=headers,
            json={"email": user.email},
        )
        assert email_dup.status_code == 409
        missing = client.get("/api/v1/users/00000000-0000-0000-0000-000000000001", headers=headers)
        assert missing.status_code == 404
        oldest = client.get("/api/v1/users", headers=headers, params={"sort": "oldest", "page_size": 5})
        assert oldest.status_code == 200
        newest = client.get("/api/v1/users", headers=headers, params={"sort": "newest", "page_size": 5})
        assert newest.status_code == 200
        if oldest.json()["items"] and newest.json()["items"]:
            assert oldest.json()["items"][0]["id"] != newest.json()["items"][0]["id"] or oldest.json()["total"] <= 1
    finally:
        if created_id is not None:
            db.query(AuditLog).filter(AuditLog.target_id == str(created_id)).delete()
            db.query(UserRole).filter(UserRole.user_id == created_id).delete()
            db.query(UserSession).filter(UserSession.user_id == created_id).delete()
            target = db.get(User, created_id)
            if target is not None:
                db.delete(target)
            db.commit()
        db.close()


def test_admin_panel_login_matches_phone_and_does_not_send_a_real_code():
    """Mock sender only. A wrong phone or a non-admin must not send a code."""
    db = SessionLocal()
    phone = _phone()
    other = _phone()
    email = f"panel{phone}@example.com"
    plain_phone = _phone()
    plain_email = f"plain{plain_phone}@example.com"
    created_ids: list = []

    class CountSender(MockOtpSender):
        def __init__(self) -> None:
            self.sent = 0

        def send(self, phone_e164: str, code: str) -> None:
            assert code.isdigit() and len(code) == 6
            self.sent += 1

    sender = CountSender()
    try:
        ensure_demo_seed(db)
        seed(db)
        db.commit()
        admin = User(
            full_name="Panel Admin",
            email=email,
            country_code="+968",
            phone_national=phone,
            phone_e164=f"+968{phone}",
            password_hash=hash_password("Unused#2026"),
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        plain = User(
            full_name="Panel User",
            email=plain_email,
            country_code="+968",
            phone_national=plain_phone,
            phone_e164=f"+968{plain_phone}",
            password_hash=hash_password("Unused#2026"),
            is_active=True,
            is_banned=False,
            is_verified=True,
        )
        db.add(admin)
        db.add(plain)
        db.flush()
        created_ids.extend([admin.id, plain.id])
        service = AccountService(db, sender)
        service._set_role(admin, "admin")
        service._set_role(plain, "user")
        db.commit()
        challenge = service.admin_panel_login(email, "+968", phone, "pytest", "127.0.0.1", "pytest")
        assert challenge.purpose == "login"
        assert sender.sent == 1
        with pytest.raises(AppError) as wrong:
            service.admin_panel_login(email, "+968", other, "pytest", "127.0.0.1", "pytest")
        assert wrong.value.code == "INVALID_CREDENTIALS"
        with pytest.raises(AppError) as denied:
            service.admin_panel_login(plain_email, "+968", plain_phone, "pytest", "127.0.0.1", "pytest")
        assert denied.value.code == "INVALID_CREDENTIALS"
        assert sender.sent == 1
    finally:
        for user_id in created_ids:
            db.query(OtpVerification).filter(OtpVerification.user_id == user_id).delete()
            db.query(LoginActivity).filter(LoginActivity.user_id == user_id).delete()
            db.query(UserRole).filter(UserRole.user_id == user_id).delete()
            db.query(UserSession).filter(UserSession.user_id == user_id).delete()
            row = db.get(User, user_id)
            if row is not None:
                db.query(OtpSecurityEvent).filter(OtpSecurityEvent.phone_e164 == row.phone_e164).delete()
                db.delete(row)
        db.commit()
        db.close()
