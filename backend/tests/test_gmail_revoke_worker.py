"""Gmail revoke worker: lock reclaim + mocked Google HTTP categories."""

from __future__ import annotations

import base64
import os
from datetime import timedelta
from urllib.parse import urlparse, urlunparse

import httpx
import pytest
from sqlalchemy import create_engine, select, text
from sqlalchemy.orm import sessionmaker

from app.core.config import settings
from app.core.security import hash_password
from app.models import GmailRevokeOutbox, User
from app.services.gmail import oauth
from app.services.gmail import revoke_outbox as outbox_mod
from app.services.gmail.crypto import encrypt_text, revoke_aad

KEY = base64.urlsafe_b64encode(os.urandom(32)).decode()
TEST_DB_NAME = "cybersense_revoke_worker_test"


def _test_url() -> str:
    parts = urlparse(settings.database_url)
    return urlunparse((parts.scheme, parts.netloc, f"/{TEST_DB_NAME}", "", "", ""))


def _ensure_test_db() -> None:
    admin = create_engine(settings.database_url, isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        exists = conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": TEST_DB_NAME}).first()
        if exists is None:
            conn.execute(text(f'CREATE DATABASE "{TEST_DB_NAME}"'))
    admin.dispose()


@pytest.fixture(scope="module")
def engine():
    _ensure_test_db()
    eng = create_engine(_test_url(), pool_pre_ping=True)
    from app.core.database import Base
    import app.models.entities  # noqa: F401

    with eng.begin() as conn:
        conn.execute(text("DROP SCHEMA public CASCADE"))
        conn.execute(text("CREATE SCHEMA public"))
    Base.metadata.create_all(bind=eng)
    yield eng
    eng.dispose()


@pytest.fixture()
def db(engine, monkeypatch):
    monkeypatch.setattr(settings, "gmail_token_key", KEY)
    monkeypatch.setattr(settings, "gmail_revoke_outbox_ttl_hours", 48)
    monkeypatch.setattr(settings, "gmail_revoke_max_attempts", 5)
    monkeypatch.setattr(settings, "gmail_revoke_lock_lease_minutes", 15)
    Session = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)
    session = Session()
    for table in ("gmail_revoke_outbox", "users"):
        session.execute(text(f"TRUNCATE TABLE {table} CASCADE"))
    session.commit()
    yield session
    session.close()


def _user(db) -> User:
    user = User(
        full_name="Revoke User",
        email="revoke-worker@example.com",
        country_code="+968",
        phone_national="71118801",
        phone_e164="+96871118801",
        password_hash=hash_password("User#2026"),
        is_active=True,
        is_banned=False,
        is_verified=True,
    )
    db.add(user)
    db.flush()
    return user


def test_reclaim_stale_locks_returns_pending(db):
    user = _user(db)
    outbox_id = __import__("uuid").uuid4()
    aad = revoke_aad(outbox_id=outbox_id, user_id=user.id)
    row = GmailRevokeOutbox(
        id=outbox_id,
        user_id=user.id,
        token_ciphertext=encrypt_text("refresh-token", associated_data=aad),
        status="in_progress",
        attempts=1,
        max_attempts=5,
        created_at=outbox_mod.now() - timedelta(hours=1),
        expires_at=outbox_mod.now() + timedelta(hours=24),
        next_attempt_at=outbox_mod.now(),
        locked_at=outbox_mod.now() - timedelta(minutes=30),
        locked_by="dead-worker",
    )
    db.add(row)
    db.commit()

    count = outbox_mod.reclaim_stale_locks(db, older_than=timedelta(minutes=15))
    assert count == 1
    db.refresh(row)
    assert row.status == "pending"
    assert row.locked_at is None
    assert row.locked_by == ""
    assert row.attempts == 1
    assert row.token_ciphertext


def test_process_batch_reclaims_then_processes(db, monkeypatch):
    user = _user(db)
    outbox_id = __import__("uuid").uuid4()
    aad = revoke_aad(outbox_id=outbox_id, user_id=user.id)
    row = GmailRevokeOutbox(
        id=outbox_id,
        user_id=user.id,
        token_ciphertext=encrypt_text("refresh-token", associated_data=aad),
        status="in_progress",
        attempts=0,
        max_attempts=5,
        created_at=outbox_mod.now() - timedelta(hours=1),
        expires_at=outbox_mod.now() + timedelta(hours=24),
        next_attempt_at=outbox_mod.now(),
        locked_at=outbox_mod.now() - timedelta(minutes=60),
        locked_by="dead-worker",
    )
    db.add(row)
    db.commit()

    monkeypatch.setattr(outbox_mod, "revoke_token", lambda *a, **k: "success")
    monkeypatch.setattr(settings, "gmail_revoke_lock_lease_minutes", 15)
    result = outbox_mod.process_batch(db, limit=5, worker_id="reclaim-test")
    assert result.get("done", 0) == 1
    db.refresh(row)
    assert row.status == "done"
    assert row.token_ciphertext == ""


@pytest.mark.parametrize(
    "status_code,body,expected",
    [
        (200, b"", "success"),
        (400, b'{"error":"invalid_token"}', "already_revoked"),
        (400, b'{"error":"invalid_grant"}', "already_revoked"),
        (400, b'{"error":"other"}', "rejected"),
        (503, b"", "unavailable"),
    ],
)
def test_revoke_token_categories_mocked(monkeypatch, status_code, body, expected):
    def handler(request: httpx.Request) -> httpx.Response:
        assert "oauth2.googleapis.com/revoke" in str(request.url)
        return httpx.Response(status_code, content=body)

    transport = httpx.MockTransport(handler)

    def fake_post(url, **kwargs):
        with httpx.Client(transport=transport) as client:
            return client.post(url, **kwargs)

    monkeypatch.setattr(httpx, "post", fake_post)
    assert oauth.revoke_token("tok", timeout=2) == expected


def test_revoke_token_timeout(monkeypatch):
    def fake_post(*a, **k):
        raise httpx.TimeoutException("slow")

    monkeypatch.setattr(httpx, "post", fake_post)
    assert oauth.revoke_token("tok", timeout=1) == "timeout"


def test_revoke_token_network_error(monkeypatch):
    def fake_post(*a, **k):
        raise httpx.ConnectError("down")

    monkeypatch.setattr(httpx, "post", fake_post)
    assert oauth.revoke_token("tok", timeout=1) == "network_error"


def test_revoke_token_empty():
    assert oauth.revoke_token("", timeout=1) == "empty"
