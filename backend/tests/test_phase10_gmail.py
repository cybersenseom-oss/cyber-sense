"""Phase 10: permission explanation and single-message fetch."""

from __future__ import annotations

from app.services.gmail.oauth import READONLY_SCOPE
from app.services.gmail.service import get_message, permissions_explained


def test_permissions_explained_is_readonly_only():
    info = permissions_explained()
    assert info["scope"] == READONLY_SCOPE
    assert any("Read" in item for item in info["requested"])
    joined = " ".join(info["not_requested"]).lower()
    assert "send" in joined
    assert "delete" in joined
    assert "password" in joined
    assert "AES-GCM" in info["token_storage"]


def test_get_message_returns_headers_links_preview(monkeypatch):
    from app.core.database import SessionLocal
    from app.models import User
    from sqlalchemy import select
    from tests.conftest import ensure_demo_seed

    payload = {
        "id": "msg1",
        "internalDate": "1700000000000",
        "payload": {
            "headers": [
                {"name": "From", "value": "phish@example.com"},
                {"name": "To", "value": "you@example.com"},
                {"name": "Subject", "value": "Verify now"},
                {"name": "Date", "value": "Mon, 01 Jan 2024 00:00:00 +0000"},
            ],
            "mimeType": "text/plain",
            "body": {
                "data": __import__("base64").urlsafe_b64encode(
                    b"Click https://evil.example/login please"
                ).decode().rstrip("=")
            },
        },
    }

    monkeypatch.setattr("app.services.gmail.service._access", lambda db, user: "token")
    monkeypatch.setattr("app.services.gmail.service.message", lambda access, mid, full: payload)

    db = SessionLocal()
    try:
        ensure_demo_seed(db)
        user = db.scalar(select(User).where(User.email == "user@cybersense.app"))
        assert user is not None
        row = get_message(db, user, "msg1")
        assert row["sender"] == "phish@example.com"
        assert row["headers"]["Subject"] == "Verify now"
        assert row["links"] == ["https://evil.example/login"]
        assert "Click" in row["preview"]
        assert len(row["preview"]) <= 500
    finally:
        db.close()
