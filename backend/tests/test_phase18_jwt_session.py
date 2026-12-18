"""Phase 18: JWT validation and absolute session expiry."""

from __future__ import annotations

from datetime import timedelta
from uuid import uuid4

import jwt
import pytest
from sqlalchemy import select

from app.api.deps import _user_from_access
from app.core import config as config_mod
from app.core.database import SessionLocal
from app.core.errors import AppError
from app.core.security import access_token, decode_token, encode_token, hash_token, new_token
from app.models import User, UserSession
from app.services.accounts import AccountService, now, seed
from app.services.otp_provider import MockOtpSender
from tests.conftest import ensure_demo_seed


@pytest.fixture
def db():
    session = SessionLocal()
    try:
        ensure_demo_seed(session)
        yield session
    finally:
        session.close()


def test_decode_token_rejects_garbage():
    with pytest.raises(AppError) as err:
        decode_token("not-a-jwt")
    assert err.value.status_code == 401
    assert err.value.code == "UNAUTHORIZED"


def test_decode_token_rejects_wrong_secret():
    token = jwt.encode(
        {"sub": str(uuid4()), "type": "access", "exp": now() + timedelta(minutes=5)},
        "wrong-secret-value-xxxxxxxxxxxxxxxx",
        algorithm=config_mod.settings.jwt_algorithm,
    )
    with pytest.raises(AppError) as err:
        decode_token(token)
    assert err.value.status_code == 401


def test_decode_token_rejects_expired_exp():
    token = encode_token(
        {
            "sub": str(uuid4()),
            "sid": str(uuid4()),
            "type": "access",
            "exp": now() - timedelta(minutes=1),
        }
    )
    with pytest.raises(AppError) as err:
        decode_token(token)
    assert err.value.status_code == 401


def test_access_path_rejects_refresh_token_type(db):
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    assert admin is not None
    raw = new_token()
    session = UserSession(
        user_id=admin.id,
        refresh_token_hash=hash_token(raw),
        device_name="pytest",
        ip_address="127.0.0.1",
        user_agent="pytest",
        expires_at=now() + timedelta(days=7),
        last_used_at=now(),
    )
    db.add(session)
    db.commit()
    refresh_shaped = encode_token(
        {
            "sub": str(admin.id),
            "sid": str(session.id),
            "type": "refresh",
            "exp": now() + timedelta(minutes=5),
        }
    )
    with pytest.raises(AppError) as err:
        _user_from_access(refresh_shaped, db)
    assert err.value.status_code == 401


def test_absolute_session_expiry_blocks_refresh_and_access(db):
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    assert admin is not None
    raw = new_token()
    session = UserSession(
        user_id=admin.id,
        refresh_token_hash=hash_token(raw),
        device_name="pytest",
        ip_address="127.0.0.1",
        user_agent="pytest",
        expires_at=now() - timedelta(minutes=1),
        last_used_at=now(),
    )
    db.add(session)
    db.commit()

    service = AccountService(db, MockOtpSender())
    with pytest.raises(AppError) as refresh_err:
        service.refresh(raw, "device", "127.0.0.1")
    assert refresh_err.value.status_code == 401

    token = access_token(admin.id, session.id, "admin")
    with pytest.raises(AppError) as access_err:
        _user_from_access(token, db)
    assert access_err.value.status_code == 401


def test_valid_access_token_resolves_current_user(db):
    seed(db)
    db.commit()
    admin = db.scalar(select(User).where(User.email == "admin@cybersense.app"))
    assert admin is not None
    raw = new_token()
    session = UserSession(
        user_id=admin.id,
        refresh_token_hash=hash_token(raw),
        device_name="pytest",
        ip_address="127.0.0.1",
        user_agent="pytest",
        expires_at=now() + timedelta(days=7),
        last_used_at=now(),
    )
    db.add(session)
    db.commit()
    token = access_token(admin.id, session.id, "admin")
    current = _user_from_access(token, db)
    assert current.user.id == admin.id
    assert current.session_id == session.id
