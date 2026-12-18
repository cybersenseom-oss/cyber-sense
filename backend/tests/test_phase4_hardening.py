"""Phase 4 closing hardening: schema guard, RBAC, outbox gaps, retention immutability."""

from __future__ import annotations

import base64
import os
import uuid
from datetime import timedelta
from urllib.parse import urlparse, urlunparse

import pytest
from sqlalchemy import create_engine, func, select, text
from sqlalchemy.orm import sessionmaker

from app.core.config import settings
from app.core.errors import AppError
from app.core.schema_compat import REQUIRED_REVISION, SchemaCompatibilityError, check_schema_compatibility
from app.core.security import hash_password, normalize_phone, verify_password
from app.models import (
    AuditLog,
    GmailAccount,
    GmailRevokeOutbox,
    Permission,
    Role,
    RolePermission,
    User,
    UserRole,
)
from app.services.accounts import AccountService, ensure_erase_permission, has_permission, role_name, seed
from app.services.anonymize import anonymize_user_row, discarded_argon2_hash, tombstone_email, tombstone_phones
from app.services.erasure import erase_account
from app.services.gmail.crypto import decrypt_text, encrypt_text, revoke_aad
from app.services.gmail import revoke_outbox as outbox_mod
from app.services.otp_provider import MockOtpSender
from app.services.retention import apply_deletes, preview, with_advisory_lock

KEY = base64.urlsafe_b64encode(os.urandom(32)).decode()
MIG_DB = "cybersense_mig_verify"


@pytest.fixture()
def db(monkeypatch):
    from app.core.database import SessionLocal

    monkeypatch.setattr(settings, "gmail_token_key", KEY)
    monkeypatch.setattr(settings, "gmail_revoke_outbox_ttl_hours", 48)
    monkeypatch.setattr(settings, "gmail_revoke_max_attempts", 3)
    monkeypatch.setattr(settings, "retention_kill_switch", True)
    monkeypatch.setattr(settings, "retention_dry_run_default", True)
    session = SessionLocal()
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


def _user(db, email, phone, role="user"):
    user = User(
        full_name="Hardening User",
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
    AccountService(db, MockOtpSender())._set_role(user, role)
    db.commit()
    db.refresh(user)
    return user


def test_schema_compat_passes_on_ci(db):
    check_schema_compatibility(db)


def test_schema_compat_rejects_stamped_008_even_if_objects_exist(db):
    db.execute(text("UPDATE alembic_version SET version_num = '008_news_author_set_null'"))
    db.commit()
    with pytest.raises(SchemaCompatibilityError) as exc:
        check_schema_compatibility(db)
    message = str(exc.value)
    assert "009_gmail_revoke_outbox" in message
    assert "password" not in message.lower()
    assert "@" not in message
    db.execute(text("UPDATE alembic_version SET version_num = '009_gmail_revoke_outbox'"))
    db.commit()
    check_schema_compatibility(db)


def test_user_role_cannot_erase_admin_role_has_erase(db):
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    user = _user(db, "plain@example.com", "71110001")
    assert has_permission(admin, "users.erase")
    assert not has_permission(user, "users.erase")
    # ensure helper does not grant to user role
    ensure_erase_permission(db)
    db.commit()
    erase_perm = db.scalar(select(Permission).where(Permission.code == "users.erase"))
    user_role = db.scalar(select(Role).where(Role.name == "user"))
    linked = db.scalar(
        select(RolePermission).where(RolePermission.role_id == user_role.id, RolePermission.permission_id == erase_perm.id)
    )
    assert linked is None


def test_anonymized_user_cannot_login_or_normalize_phone(db):
    user = _user(db, "gone@example.com", "71110002")
    pwd_ok = verify_password("User#2026", user.password_hash)
    assert pwd_ok
    erase_account(db, target_user_id=user.id, actor_user_id=user.id, source="self")
    db.expire_all()
    erased = db.get(User, user.id)
    assert erased.email == tombstone_email(user.id)
    assert erased.password_hash.startswith("$argon2id$")
    assert not verify_password("User#2026", erased.password_hash)
    country, national, _ = tombstone_phones(user.id)
    with pytest.raises(AppError):
        normalize_phone(country, national)
    service = AccountService(db, MockOtpSender())
    with pytest.raises(AppError) as exc:
        service.login(tombstone_email(user.id), "User#2026", "dev", "1.1.1.1", "ua")
    assert exc.value.code == "INVALID_CREDENTIALS"
    # re-anonymize is idempotent on row
    anonymize_user_row(erased)
    db.commit()
    assert db.get(User, user.id).email == tombstone_email(user.id)


def test_discarded_hash_is_unique_argon2id():
    a = discarded_argon2_hash()
    b = discarded_argon2_hash()
    assert a.startswith("$argon2id$") and b.startswith("$argon2id$")
    assert a != b


def test_outbox_ttl_wipes_ciphertext(db, monkeypatch):
    user = _user(db, "ttl@example.com", "71110003")
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", refresh_token_encrypted=encrypt_text("refresh-secret"), access_token_encrypted="", status="connected"))
    db.commit()
    erase_account(db, target_user_id=user.id, actor_user_id=user.id, source="self")
    row = db.scalar(select(GmailRevokeOutbox).where(GmailRevokeOutbox.user_id == user.id))
    row.expires_at = outbox_mod.now() - timedelta(seconds=1)
    db.commit()
    outbox_mod.expire_stale(db)
    db.expire_all()
    done = db.get(GmailRevokeOutbox, row.id)
    assert done.status == "expired"
    assert done.token_ciphertext == ""


def test_outbox_restart_preserves_pending_ciphertext(db):
    user = _user(db, "restart@example.com", "71110004")
    db.add(GmailAccount(user_id=user.id, email_address="g@example.com", refresh_token_encrypted=encrypt_text("refresh-secret"), access_token_encrypted="", status="connected"))
    db.commit()
    erase_account(db, target_user_id=user.id, actor_user_id=user.id, source="self")
    row = db.scalar(select(GmailRevokeOutbox).where(GmailRevokeOutbox.user_id == user.id))
    cipher = row.token_ciphertext
    assert cipher
    # simulate process restart: new session still sees pending ciphertext
    from app.core.database import SessionLocal

    other = SessionLocal()
    try:
        again = other.get(GmailRevokeOutbox, row.id)
        assert again.status == "pending"
        assert again.token_ciphertext == cipher
        plain = decrypt_text(again.token_ciphertext, associated_data=revoke_aad(outbox_id=again.id, user_id=user.id))
        assert plain == "refresh-secret"
    finally:
        other.close()


def test_retention_dry_run_is_immutable(db):
    before_users = db.scalar(select(func.count()).select_from(User))
    before_audit = db.scalar(select(func.count()).select_from(AuditLog))
    report = with_advisory_lock(db, lambda s: preview(s, dry_run=True))
    refused = apply_deletes(db)
    assert report.dry_run and report.kill_switch and not report.applied
    assert refused.applied is False
    assert db.scalar(select(func.count()).select_from(User)) == before_users
    assert db.scalar(select(func.count()).select_from(AuditLog)) == before_audit


def test_advisory_lock_blocks_second_retention_job(db):
    from app.core.database import SessionLocal
    from app.services import retention as retention_mod

    holder = SessionLocal()
    try:
        got_lock = holder.execute(text("SELECT pg_try_advisory_lock(:k)"), {"k": retention_mod.ADVISORY_LOCK_KEY}).scalar()
        assert got_lock
        report = with_advisory_lock(db, preview)
        assert any("advisory lock" in note.lower() for note in report.notes)
    finally:
        holder.execute(text("SELECT pg_advisory_unlock(:k)"), {"k": retention_mod.ADVISORY_LOCK_KEY})
        holder.close()


def test_new_audit_metadata_rejects_phone_and_token_keys(db):
    from app.services.audit_privacy import sanitize_audit_metadata

    clean = sanitize_audit_metadata({"purpose": "login", "phone": "+96871110000", "token": "abc", "version": "1"})
    assert clean == {"purpose": "login", "version": "1"}


def test_migration_009_roundtrip_on_isolated_mig_db():
    """Upgrade/downgrade/upgrade on cybersense_mig_verify only. Never touches live DB name."""
    from alembic import command
    from alembic.config import Config
    from app.core.database import Base
    import app.models.entities  # noqa: F401

    owner = settings.database_url
    live_name = (urlparse(owner).path or "").lstrip("/")
    assert live_name != MIG_DB
    parts = urlparse(owner)
    mig_url = urlunparse((parts.scheme, parts.netloc, f"/{MIG_DB}", "", "", ""))

    admin = create_engine(owner, isolation_level="AUTOCOMMIT")
    with admin.connect() as conn:
        if conn.execute(text("SELECT 1 FROM pg_database WHERE datname = :n"), {"n": MIG_DB}).first() is None:
            conn.execute(text(f'CREATE DATABASE "{MIG_DB}"'))
    admin.dispose()

    eng = create_engine(mig_url, pool_pre_ping=True)
    with eng.begin() as conn:
        conn.execute(text("DROP SCHEMA public CASCADE"))
        conn.execute(text("CREATE SCHEMA public"))
    # Build a 008-compatible baseline by create_all then removing 009 objects.
    Base.metadata.create_all(bind=eng)
    with eng.begin() as conn:
        conn.execute(text("DROP TABLE IF EXISTS gmail_revoke_outbox CASCADE"))
        conn.execute(text("ALTER TABLE users DROP COLUMN IF EXISTS erasure_started_at"))
        conn.execute(text("ALTER TABLE users DROP COLUMN IF EXISTS anonymized_at"))
        conn.execute(text("CREATE TABLE IF NOT EXISTS alembic_version (version_num VARCHAR(32) NOT NULL)"))
        conn.execute(text("DELETE FROM alembic_version"))
        conn.execute(text("INSERT INTO alembic_version (version_num) VALUES ('008_news_author_set_null')"))
        # sample row to prove upgrade/downgrade keeps users
        conn.execute(
            text(
                "INSERT INTO users (id, full_name, email, country_code, phone_national, phone_e164, password_hash, is_active, is_banned, is_verified) "
                "VALUES (:id, 'Mig User', 'mig@example.com', '+968', '71110999', '+96871110999', :ph, true, false, true)"
            ),
            {"id": str(uuid.uuid4()), "ph": hash_password("User#2026")},
        )

    os.environ["ALEMBIC_DATABASE_URL"] = mig_url
    cfg = Config(os.path.join(os.path.dirname(__file__), "..", "alembic.ini"))
    command.upgrade(cfg, "009_gmail_revoke_outbox")
    with eng.connect() as conn:
        assert conn.execute(text("select version_num from alembic_version")).scalar() == REQUIRED_REVISION
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar()
        assert conn.execute(text("select count(*) from users where email='mig@example.com'")).scalar() == 1
        check_schema_compatibility(conn)
    command.downgrade(cfg, "008_news_author_set_null")
    with eng.connect() as conn:
        assert conn.execute(text("select to_regclass('public.gmail_revoke_outbox')")).scalar() is None
        assert conn.execute(text("select count(*) from users where email='mig@example.com'")).scalar() == 1
    command.upgrade(cfg, "009_gmail_revoke_outbox")
    with eng.connect() as conn:
        assert conn.execute(text("select version_num from alembic_version")).scalar() == REQUIRED_REVISION
        assert conn.execute(text("select count(*) from users where email='mig@example.com'")).scalar() == 1
    os.environ.pop("ALEMBIC_DATABASE_URL", None)
    eng.dispose()
