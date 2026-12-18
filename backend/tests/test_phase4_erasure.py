"""Phase 4 erasure, outbox, audit, anonymization, retention dry-run.

Uses an isolated database `cybersense_p4_test` — never the production/app data DB
for delete or anonymize assertions.
"""

from __future__ import annotations

import base64
import os
import uuid
from datetime import timedelta
from urllib.parse import urlparse, urlunparse

import pytest
from sqlalchemy import create_engine, select, text
from sqlalchemy.orm import sessionmaker

from app.core.config import settings
from app.core.errors import AppError
from app.core.security import hash_password, normalize_phone
from app.models import (
    AuditLog,
    GmailAccount,
    GmailOauthState,
    GmailRevokeOutbox,
    GmailScan,
    LoginActivity,
    OtpSecurityEvent,
    OtpVerification,
    PasswordReset,
    Permission,
    Role,
    RolePermission,
    SecurityScan,
    User,
    UserRole,
    UserSession,
)
from app.services.accounts import AccountService, has_permission, role_name, seed
from app.services.anonymize import assert_tombstone_phone_rejected, tombstone_email, tombstone_phones
from app.services.audit_privacy import sanitize_audit_metadata
from app.services.erasure import erase_account
from app.services.gmail.crypto import decrypt_text, encrypt_text, revoke_aad
from app.services.gmail import revoke_outbox as outbox_mod
from app.services.otp_provider import MockOtpSender
from app.services.retention import apply_deletes, preview, with_advisory_lock

KEY = base64.urlsafe_b64encode(os.urandom(32)).decode()
TEST_DB_NAME = "cybersense_p4_test"


def _owner_url() -> str:
    return settings.database_url


def _test_url() -> str:
    parsed = urlparse(_owner_url().replace("postgresql+psycopg://", "postgresql://"))
    # rebuild with psycopg driver for SQLAlchemy
    base = settings.database_url
    parts = urlparse(base)
    return urlunparse((parts.scheme, parts.netloc, f"/{TEST_DB_NAME}", "", "", ""))


def _ensure_test_db() -> None:
    admin = create_engine(_owner_url(), isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        exists = conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": TEST_DB_NAME}).first()
        if exists is None:
            conn.execute(text(f'CREATE DATABASE "{TEST_DB_NAME}"'))
    admin.dispose()


@pytest.fixture(scope="module")
def engine():
    """Isolated schema via SQLAlchemy metadata.

    Full alembic upgrade from empty DB cannot run historically: revision 006
    assumes guest_sessions already exists from earlier live create_all. Phase 4
    validates revision 009 additively on this isolated DB instead.
    """
    _ensure_test_db()
    test_url = _test_url()
    os.environ["ALEMBIC_DATABASE_URL"] = test_url
    eng = create_engine(test_url, pool_pre_ping=True)
    from app.core.database import Base
    import app.models.entities  # noqa: F401

    with eng.begin() as conn:
        conn.execute(text("DROP SCHEMA public CASCADE"))
        conn.execute(text("CREATE SCHEMA public"))
    Base.metadata.create_all(bind=eng)
    with eng.begin() as conn:
        conn.execute(text("CREATE TABLE IF NOT EXISTS alembic_version (version_num VARCHAR(32) NOT NULL)"))
        conn.execute(text("DELETE FROM alembic_version"))
        conn.execute(text("INSERT INTO alembic_version (version_num) VALUES ('009_gmail_revoke_outbox')"))
    yield eng
    eng.dispose()
    os.environ.pop("ALEMBIC_DATABASE_URL", None)


@pytest.fixture()
def db(engine, monkeypatch):
    monkeypatch.setattr(settings, "gmail_token_key", KEY)
    monkeypatch.setattr(settings, "gmail_revoke_outbox_ttl_hours", 48)
    monkeypatch.setattr(settings, "gmail_revoke_max_attempts", 3)
    monkeypatch.setattr(settings, "retention_kill_switch", True)
    monkeypatch.setattr(settings, "retention_dry_run_default", True)
    Session = sessionmaker(bind=engine, autoflush=False, autocommit=False, expire_on_commit=False)
    session = Session()
    # clean tables between tests (isolated DB only)
    for table in (
        "gmail_revoke_outbox",
        "gmail_scans",
        "gmail_oauth_states",
        "gmail_accounts",
        "security_scans",
        "password_resets",
        "otp_security_events",
        "otp_verifications",
        "login_activities",
        "user_sessions",
        "user_roles",
        "audit_logs",
        "privacy_acceptances",
        "users",
        "role_permissions",
        "roles",
        "permissions",
    ):
        session.execute(text(f"TRUNCATE {table} CASCADE"))
    session.commit()
    seed(session)
    session.commit()
    try:
        yield session
    finally:
        session.close()


def _make_user(db, *, email: str, phone: str, role: str = "user") -> User:
    user = User(
        full_name="Test Person",
        email=email,
        country_code="+968",
        phone_national=phone,
        phone_e164=f"+968{phone}",
        password_hash=hash_password("User#2026"),
        is_active=True,
        is_banned=False,
        is_verified=True,
    )
    db.add(user)
    db.flush()
    from app.services.accounts import AccountService

    AccountService(db, MockOtpSender())._set_role(user, role)
    db.commit()
    db.refresh(user)
    return user


def _admin(db) -> User:
    return db.scalar(select(User).where(User.email == "admin@cybersense.app"))


def test_schema_has_phase4_objects(engine):
    with engine.connect() as conn:
        cols = {r[0] for r in conn.execute(text(
            "select column_name from information_schema.columns where table_name='users'"
        ))}
        assert "erasure_started_at" in cols and "anonymized_at" in cols
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar()


def test_tombstone_phone_rejected_by_normalize_phone():
    uid = uuid.uuid4()
    assert_tombstone_phone_rejected(uid)
    country, national, e164 = tombstone_phones(uid)
    with pytest.raises(AppError):
        normalize_phone(country, national)
    assert e164.startswith("+000")
    assert not national.startswith(("7", "9")) or len(national) != 8 or not national.isdigit()


def test_disable_and_ban_do_not_erase(db):
    user = _make_user(db, email="keep@example.com", phone="71111111")
    db.add(SecurityScan(user_id=user.id, kind="link", preview="https://example.com", level="low", verdict="Safe", confidence="High", findings=[], providers=[], summary="ok"))
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", access_token_encrypted=encrypt_text("tok"), status="connected"))
    db.add(OtpSecurityEvent(phone_e164=user.phone_e164, purpose="login", kind="issued", ip_address="1.1.1.1"))
    db.commit()
    service = AccountService(db, MockOtpSender())
    admin = _admin(db)
    service.update_user(admin, user.id, None, False, None, False)
    db.refresh(user)
    assert user.is_active is False
    assert db.scalar(select(SecurityScan).where(SecurityScan.user_id == user.id)) is not None
    assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id)) is not None
    assert db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == user.phone_e164)) is not None

    user2 = _make_user(db, email="ban@example.com", phone="72222222")
    db.add(SecurityScan(user_id=user2.id, kind="link", preview="https://example.com", level="low", verdict="Safe", confidence="High", findings=[], providers=[], summary="ok"))
    db.commit()
    service.update_user(admin, user2.id, None, None, True, False)
    db.refresh(user2)
    assert user2.is_banned is True
    assert db.scalar(select(SecurityScan).where(SecurityScan.user_id == user2.id)) is not None


def test_soft_delete_is_not_full_erase(db):
    user = _make_user(db, email="soft@example.com", phone="73333333")
    db.add(SecurityScan(user_id=user.id, kind="link", preview="https://example.com", level="low", verdict="Safe", confidence="High", findings=[], providers=[], summary="ok"))
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", access_token_encrypted=encrypt_text("tok"), status="connected"))
    db.commit()
    service = AccountService(db, MockOtpSender())
    service.update_user(_admin(db), user.id, None, None, None, True)
    db.refresh(user)
    assert user.deleted_at is not None
    assert user.erasure_started_at is None
    assert user.anonymized_at is None
    assert user.email == "soft@example.com"
    assert db.scalar(select(SecurityScan).where(SecurityScan.user_id == user.id)) is not None
    assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id)) is not None


def test_self_erase_full_local(db, monkeypatch):
    user = _make_user(db, email="erase-me@example.com", phone="74444444")
    other = _make_user(db, email="other@example.com", phone="75555555")
    db.add(UserSession(user_id=user.id, refresh_token_hash="a" * 64, device_name="phone", ip_address="9.9.9.9", user_agent="ua", last_used_at=outbox_mod.now(), expires_at=outbox_mod.now() + timedelta(days=1)))
    db.add(PasswordReset(user_id=user.id, token_hash="b" * 64, expires_at=outbox_mod.now() + timedelta(minutes=10)))
    db.add(OtpVerification(user_id=user.id, phone_e164=user.phone_e164, purpose="login", code_hash="c" * 64, max_attempts=3, pending_payload={"email": "x"}, sent_at=outbox_mod.now(), expires_at=outbox_mod.now() + timedelta(seconds=60), status="active"))
    db.add(OtpVerification(user_id=other.id, phone_e164=other.phone_e164, purpose="login", code_hash="d" * 64, max_attempts=3, pending_payload={"email": "y"}, sent_at=outbox_mod.now(), expires_at=outbox_mod.now() + timedelta(seconds=60), status="active"))
    db.add(OtpSecurityEvent(phone_e164=user.phone_e164, purpose="login", kind="issued", ip_address="1.1.1.1"))
    db.add(OtpSecurityEvent(phone_e164=other.phone_e164, purpose="login", kind="issued", ip_address="2.2.2.2"))
    db.add(SecurityScan(user_id=user.id, kind="link", preview="https://evil.example", level="high", verdict="Malicious", confidence="High", findings=[], providers=[], summary="x"))
    db.add(SecurityScan(user_id=other.id, kind="link", preview="https://ok.example", level="low", verdict="Safe", confidence="High", findings=[], providers=[], summary="y"))
    db.add(LoginActivity(user_id=user.id, email=user.email, success=True, ip_address="8.8.8.8", device_name="Pixel", user_agent="UA"))
    db.add(GmailAccount(user_id=user.id, email_address="mail@example.com", access_token_encrypted=encrypt_text("access"), refresh_token_encrypted=encrypt_text("refresh-secret"), status="connected"))
    db.add(GmailScan(user_id=user.id, gmail_message_id="m1", sender="a@b.c", subject="Hi", verdict="SAFE"))
    db.add(GmailOauthState(user_id=user.id, state_hash="e" * 64, verifier_encrypted=encrypt_text("verifier"), expires_at=outbox_mod.now() + timedelta(minutes=10)))
    db.commit()

    events_before = db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == user.phone_e164))
    assert events_before is not None
    old_phone = user.phone_e164

    service = AccountService(db, MockOtpSender())
    service.delete_account(user)

    db.expire_all()
    erased = db.get(User, user.id)
    assert erased.is_active is False
    assert erased.erasure_started_at is not None
    assert erased.anonymized_at is not None
    assert erased.email == tombstone_email(user.id)
    assert erased.password_hash.startswith("$argon2id$")
    assert db.scalar(select(UserSession).where(UserSession.user_id == user.id, UserSession.revoked_at.is_(None))) is None
    assert db.scalar(select(SecurityScan).where(SecurityScan.user_id == user.id)) is None
    assert db.scalar(select(SecurityScan).where(SecurityScan.user_id == other.id)) is not None
    assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id)) is None
    assert db.scalar(select(GmailScan).where(GmailScan.user_id == user.id)) is None
    outbox = db.scalar(select(GmailRevokeOutbox).where(GmailRevokeOutbox.user_id == user.id))
    assert outbox is not None
    assert outbox.token_ciphertext
    assert "refresh-secret" not in outbox.token_ciphertext
    # OTP events untouched by phone
    assert db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == old_phone)) is not None
    assert db.scalar(select(OtpSecurityEvent).where(OtpSecurityEvent.phone_e164 == other.phone_e164)) is not None
    other_otp = db.scalar(select(OtpVerification).where(OtpVerification.user_id == other.id))
    assert other_otp is not None and other_otp.status == "active" and other_otp.pending_payload is not None
    login = db.scalar(select(LoginActivity).where(LoginActivity.user_id == user.id))
    assert login.email == "erased@erased.invalid"
    assert login.ip_address == ""
    audit = db.scalar(select(AuditLog).where(AuditLog.action == "account.erase", AuditLog.target_id == str(user.id)))
    assert audit is not None
    assert "refresh" not in str(audit.metadata_json).lower()


def test_erase_idempotent(db):
    user = _make_user(db, email="once@example.com", phone="76666666")
    service = AccountService(db, MockOtpSender())
    service.delete_account(user)
    first = db.get(User, user.id).anonymized_at
    service.delete_account(db.get(User, user.id))
    assert db.get(User, user.id).anonymized_at == first


def test_admin_erase_permission_and_peer_admin_blocked(db):
    admin = _admin(db)
    assert has_permission(admin, "users.erase")
    peer = _make_user(db, email="peer-admin@example.com", phone="77777777", role="admin")
    target = _make_user(db, email="victim@example.com", phone="78888888")
    service = AccountService(db, MockOtpSender())
    with pytest.raises(AppError) as forbidden:
        service.erase_account_admin(admin, peer.id)
    assert forbidden.value.code == "FORBIDDEN"
    service.erase_account_admin(admin, target.id)
    assert db.get(User, target.id).anonymized_at is not None
    audit = db.scalar(select(AuditLog).where(AuditLog.action == "account.erase", AuditLog.actor_user_id == admin.id))
    assert audit is not None


def test_outbox_aad_and_worker(db, monkeypatch):
    user = _make_user(db, email="gmail@example.com", phone="79999991")
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", refresh_token_encrypted=encrypt_text("refresh-secret"), access_token_encrypted="", status="connected"))
    db.commit()
    erase_account(db, target_user_id=user.id, actor_user_id=user.id, source="self")
    row = db.scalar(select(GmailRevokeOutbox).where(GmailRevokeOutbox.user_id == user.id))
    assert row is not None
    with pytest.raises(AppError):
        decrypt_text(row.token_ciphertext, associated_data="wrong")
    plain = decrypt_text(row.token_ciphertext, associated_data=revoke_aad(outbox_id=row.id, user_id=user.id))
    assert plain == "refresh-secret"

    categories = []

    def fake_revoke(token, timeout=None):
        assert token == "refresh-secret"
        categories.append("ok")
        return "success"

    monkeypatch.setattr(outbox_mod, "revoke_token", fake_revoke)
    result = outbox_mod.process_batch(db, limit=5, worker_id="t1")
    assert result["done"] == 1
    db.expire_all()
    done = db.get(GmailRevokeOutbox, row.id)
    assert done.status == "done"
    assert done.token_ciphertext == ""
    assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id)) is None


def test_outbox_google_failure_does_not_restore_account(db, monkeypatch):
    user = _make_user(db, email="fail@example.com", phone="79999992")
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", refresh_token_encrypted=encrypt_text("refresh-secret"), access_token_encrypted="", status="connected"))
    db.commit()
    erase_account(db, target_user_id=user.id, actor_user_id=user.id, source="self")
    monkeypatch.setattr(outbox_mod, "revoke_token", lambda *a, **k: "timeout")
    outbox_mod.process_batch(db, limit=1, worker_id="t2")
    assert db.scalar(select(GmailAccount).where(GmailAccount.user_id == user.id)) is None
    row = db.scalar(select(GmailRevokeOutbox).where(GmailRevokeOutbox.user_id == user.id))
    assert row.status in {"pending", "failed"}
    assert row.token_ciphertext != "" or row.status == "failed"


def test_two_workers_claim_distinct_rows(db, monkeypatch):
    users = []
    for i in range(2):
        u = _make_user(db, email=f"w{i}@example.com", phone=f"7900000{i}")
        db.add(GmailAccount(user_id=u.id, email_address=f"g{i}@example.com", refresh_token_encrypted=encrypt_text(f"tok{i}"), access_token_encrypted="", status="connected"))
        users.append(u)
    db.commit()
    for u in users:
        erase_account(db, target_user_id=u.id, actor_user_id=u.id, source="self")

    claimed = []

    def capture_revoke(token, timeout=None):
        claimed.append(token)
        return "success"

    monkeypatch.setattr(outbox_mod, "revoke_token", capture_revoke)
    # sequential claims still prove skip_locked path works with two rows
    r1 = outbox_mod.claim_next(db, "w-a")
    r2 = outbox_mod.claim_next(db, "w-b")
    assert r1 is not None and r2 is not None
    assert r1.id != r2.id
    db.rollback()


def test_otp_audit_uses_challenge_id_not_phone(db):
    service = AccountService(db, MockOtpSender())
    phone = "79123456"
    challenge = service.register("Audit User", f"{phone}@example.com", "+968", phone, "User#2026", "127.0.0.1")
    row = db.scalar(select(AuditLog).where(AuditLog.action == "otp.issued").order_by(AuditLog.created_at.desc()))
    assert row is not None
    assert row.target_id == str(challenge.challenge_id)
    assert "+968" not in row.target_id
    assert "purpose" in row.metadata_json
    assert sanitize_audit_metadata({"purpose": "login", "phone": "+968", "token": "x"}) == {"purpose": "login"}


def test_retention_dry_run_changes_nothing(db):
    user = _make_user(db, email="ret@example.com", phone="79222222")
    db.add(UserSession(user_id=user.id, refresh_token_hash="f" * 64, device_name="x", ip_address="", user_agent="", last_used_at=outbox_mod.now(), expires_at=outbox_mod.now() + timedelta(days=1)))
    db.commit()
    before = db.scalar(select(UserSession).where(UserSession.user_id == user.id))
    report = with_advisory_lock(db, preview)
    assert report.dry_run is True
    assert report.applied is False
    assert report.kill_switch is True
    db.expire_all()
    after = db.scalar(select(UserSession).where(UserSession.user_id == user.id))
    assert after is not None and after.id == before.id
    refused = apply_deletes(db)
    assert refused.applied is False
    assert db.scalar(select(UserSession).where(UserSession.user_id == user.id)) is not None


def test_z_alembic_009_upgrade_downgrade_isolated(engine):
    """Exercise only revision 009 on the isolated DB. Never touches production.

    Named with z_ prefix so it runs after data tests and restores head.
    """
    from alembic import command
    from alembic.config import Config

    os.environ["ALEMBIC_DATABASE_URL"] = _test_url()
    cfg = Config(os.path.join(os.path.dirname(__file__), "..", "alembic.ini"))
    # Start from stamped 008 without outbox objects.
    with engine.begin() as conn:
        conn.execute(text("DROP TABLE IF EXISTS gmail_revoke_outbox CASCADE"))
        conn.execute(text("ALTER TABLE users DROP COLUMN IF EXISTS erasure_started_at"))
        conn.execute(text("ALTER TABLE users DROP COLUMN IF EXISTS anonymized_at"))
        conn.execute(text("DELETE FROM alembic_version"))
        conn.execute(text("INSERT INTO alembic_version (version_num) VALUES ('008_news_author_set_null')"))
    command.upgrade(cfg, "009_gmail_revoke_outbox")
    with engine.connect() as conn:
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar()
        assert conn.execute(text("select version_num from alembic_version")).scalar() == "009_gmail_revoke_outbox"
    command.downgrade(cfg, "008_news_author_set_null")
    with engine.connect() as conn:
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar() is None
        assert conn.execute(text("select version_num from alembic_version")).scalar() == "008_news_author_set_null"
    command.upgrade(cfg, "009_gmail_revoke_outbox")
    with engine.connect() as conn:
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar()
        cols = {r[0] for r in conn.execute(text(
            "select column_name from information_schema.columns where table_name='users'"
        ))}
        assert "erasure_started_at" in cols and "anonymized_at" in cols
