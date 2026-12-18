"""Connect a Cyber Sense user to their own Gmail account. Tokens never leave the server."""

from __future__ import annotations

import json
from datetime import timedelta
from html import escape

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.models import GmailAccount, GmailOauthState, GmailScan, User
from app.services.accounts import now
from app.services.gmail.analyze import analyze_message
from app.services.gmail.client import list_messages, message, profile
from app.services.gmail.crypto import decrypt_text, encrypt_text
from app.services.gmail.oauth import (
    READONLY_SCOPE,
    authorization_url,
    exchange_code,
    expires_in,
    new_state,
    new_verifier,
    refresh_access,
    require_config,
    revoke_token,
    state_hash,
)
from app.services.gmail.parse import header, parse_message

_STATE_MINUTES = 10


def permissions_explained() -> dict:
    """Shown before Google redirect. Secrets stay on the server."""
    return {
        "scope": READONLY_SCOPE,
        "requested": [
            "Read your Gmail messages (metadata and content for local phishing analysis)",
        ],
        "not_requested": [
            "Send email",
            "Delete or modify messages",
            "Change Gmail settings",
            "Your Google password",
        ],
        "token_storage": "AES-GCM on the Cyber Sense server only. Tokens are never returned to the mobile app.",
        "note": "Cyber Sense never asks for your Google password. Review Google's consent screen before approving.",
    }


def connect_url(db: Session, user: User, *, reconnect: bool) -> str:
    require_config()
    state = new_state()
    verifier = new_verifier()
    db.add(GmailOauthState(user_id=user.id, state_hash=state_hash(state), verifier_encrypted=encrypt_text(verifier), expires_at=now() + timedelta(minutes=_STATE_MINUTES)))
    db.commit()
    account = _account(db, user.id)
    prompt = reconnect or account is None or not account.refresh_token_encrypted
    return authorization_url(state, verifier, prompt_consent=prompt)


def connect_start(db: Session, user: User, *, reconnect: bool) -> dict:
    """Authorization URL plus the permission explanation shown before redirect."""
    return {
        "authorization_url": connect_url(db, user, reconnect=reconnect),
        "permissions": permissions_explained(),
    }


def finish_callback(db: Session, state: str, code: str, error: str) -> str:
    if not state:
        return _page("Gmail was not connected. Return to Cyber Sense and try again.")
    row = db.scalar(select(GmailOauthState).where(GmailOauthState.state_hash == state_hash(state)))
    if row is None or row.used_at is not None or row.expires_at < now():
        return _page("This Gmail authorization link is no longer valid. Return to Cyber Sense and try again.")
    row.used_at = now()
    db.commit()
    if error or not code:
        return _page("Google did not grant Gmail access. Return to Cyber Sense.")
    try:
        verifier = decrypt_text(row.verifier_encrypted)
        tokens = exchange_code(code, verifier)
        access = str(tokens["access_token"])
        identity = profile(access)
        email = str(identity.get("emailAddress") or "")[:255]
        if not email:
            raise AppError("GMAIL_UNAVAILABLE", "Gmail could not be reached", 502)
        _save_account(db, row.user_id, email, tokens)
    except AppError:
        return _page("Gmail could not be connected. Return to Cyber Sense and try again.")
    return _page("تم ربط جيميل. Gmail is connected. اضغط Cyber Sense في أعلى اليسار للرجوع إلى التطبيق، ثم افتح صفحة جيميل.")


def status_for(db: Session, user: User) -> dict:
    account = _account(db, user.id)
    if account is None or account.status != "connected":
        return {"connected": False, "email": None, "status": "disconnected", "scopes": [], "last_sync_at": None, "token_expired": None}
    return {
        "connected": True,
        "email": account.email_address,
        "status": account.status,
        "scopes": [item for item in account.scopes.split() if item],
        "last_sync_at": account.last_sync_at.isoformat() if account.last_sync_at else None,
        "token_expired": account.token_expires_at is None or account.token_expires_at <= now(),
    }


def get_message(db: Session, user: User, message_id: str) -> dict:
    """Fetch one message for local analysis. Full body is not persisted."""
    message_id = (message_id or "").strip()
    if not message_id or len(message_id) > 128:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    access = _access(db, user)
    try:
        full = message(access, message_id, full=True)
    except AppError as exc:
        if exc.code == "GMAIL_REVOKED":
            _mark_revoked(db, user.id)
        raise
    parsed = parse_message(full)
    payload = full.get("payload") or {}
    return {
        "id": parsed["id"],
        "sender": parsed["sender"],
        "recipient": parsed["recipient"],
        "subject": parsed["subject"],
        "received_at": parsed["received_at"].isoformat() if parsed["received_at"] else None,
        "headers": {
            "From": header(payload, "From"),
            "To": header(payload, "To"),
            "Subject": header(payload, "Subject"),
            "Date": header(payload, "Date"),
        },
        "links": parsed["urls"],
        "preview": (parsed["text"] or "")[:500],
        "attachments": [
            {"filename": item["filename"], "mime_type": item["mime_type"], "dangerous": item["dangerous"]}
            for item in parsed["attachments"]
        ],
    }


def inbox(db: Session, user: User, *, page_token: str, query: str, limit: int) -> dict:
    access = _access(db, user)
    try:
        listed = list_messages(access, page_token=page_token, query=query, limit=limit)
    except AppError as exc:
        if exc.code == "GMAIL_REVOKED":
            _mark_revoked(db, user.id)
        raise
    messages = []
    for item in (listed.get("messages") or [])[:limit]:
        meta = message(access, str(item.get("id") or ""), full=False)
        parsed = parse_message(meta)
        saved = db.scalar(select(GmailScan).where(GmailScan.user_id == user.id, GmailScan.gmail_message_id == parsed["id"]))
        messages.append({
            "id": parsed["id"],
            "sender": parsed["sender"],
            "subject": parsed["subject"],
            "received_at": parsed["received_at"].isoformat() if parsed["received_at"] else None,
            "scanned": saved is not None,
            "verdict": saved.verdict if saved else None,
            "risk_score": saved.risk_score if saved else None,
        })
    account = _account(db, user.id)
    if account is not None:
        account.last_sync_at = now()
        db.commit()
    return {"messages": messages, "next_page_token": listed.get("nextPageToken")}


def scan_messages(db: Session, user: User, *, message_ids: list[str], query: str, limit: int) -> dict:
    access = _access(db, user)
    ids = [item.strip() for item in message_ids if item.strip()][:limit]
    if not ids:
        listed = list_messages(access, page_token="", query=query, limit=limit)
        ids = [str(item.get("id") or "") for item in (listed.get("messages") or []) if item.get("id")][:limit]
    results = []
    for message_id in ids:
        full = message(access, message_id, full=True)
        parsed = parse_message(full)
        result = analyze_message(parsed)
        _store_scan(db, user.id, result)
        results.append(_public_result(result))
    account = _account(db, user.id)
    if account is not None:
        account.last_sync_at = now()
    db.commit()
    return {"results": results}


def stored_scans(db: Session, user: User) -> dict:
    rows = db.scalars(select(GmailScan).where(GmailScan.user_id == user.id).order_by(GmailScan.scanned_at.desc()).limit(50)).all()
    results = []
    counts = {"total": 0, "SAFE": 0, "SUSPICIOUS": 0, "MALICIOUS": 0, "UNKNOWN": 0}
    for row in rows:
        counts["total"] += 1
        counts[row.verdict] = counts.get(row.verdict, 0) + 1
        results.append({
            "id": row.gmail_message_id,
            "sender": row.sender,
            "subject": row.subject,
            "received_at": row.received_at.isoformat() if row.received_at else None,
            "risk_score": row.risk_score,
            "verdict": row.verdict,
            "reasons": json.loads(row.reasons or "[]"),
            "suspicious_urls": json.loads(row.suspicious_urls or "[]"),
            "providers": json.loads(row.providers or "[]"),
            "recommendation": row.recommendation,
            "scanned": True,
        })
    return {"summary": counts, "results": results}


def disconnect(db: Session, user: User) -> None:
    account = _account(db, user.id)
    if account is not None:
        token = ""
        if account.refresh_token_encrypted:
            try:
                token = decrypt_text(account.refresh_token_encrypted)
            except AppError:
                token = ""
        elif account.access_token_encrypted:
            try:
                token = decrypt_text(account.access_token_encrypted)
            except AppError:
                token = ""
        revoke_token(token)
        db.delete(account)
    for row in db.scalars(select(GmailScan).where(GmailScan.user_id == user.id)).all():
        db.delete(row)
    for row in db.scalars(select(GmailOauthState).where(GmailOauthState.user_id == user.id)).all():
        db.delete(row)
    db.commit()


def _access(db: Session, user: User) -> str:
    account = _account(db, user.id)
    if account is None or account.status != "connected":
        raise AppError("GMAIL_DISCONNECTED", "Connect Gmail before scanning.", 409)
    expired = account.token_expires_at is None or account.token_expires_at <= now()
    if not expired and account.access_token_encrypted:
        return decrypt_text(account.access_token_encrypted)
    if not account.refresh_token_encrypted:
        _mark_revoked(db, user.id)
        raise AppError("GMAIL_REVOKED", "Gmail permission is no longer valid. Connect again.", 409)
    try:
        refreshed = refresh_access(decrypt_text(account.refresh_token_encrypted))
    except AppError as exc:
        if exc.code == "GMAIL_REVOKED":
            _mark_revoked(db, user.id)
        raise
    account.access_token_encrypted = encrypt_text(str(refreshed["access_token"]))
    if refreshed.get("refresh_token"):
        account.refresh_token_encrypted = encrypt_text(str(refreshed["refresh_token"]))
    seconds = expires_in(refreshed) or 0
    account.token_expires_at = now() + timedelta(seconds=max(seconds - 60, 0))
    account.scopes = str(refreshed.get("scope") or account.scopes)[:300]
    db.commit()
    return str(refreshed["access_token"])


def _save_account(db: Session, user_id, email: str, tokens: dict) -> None:
    account = _account(db, user_id)
    if account is None:
        account = GmailAccount(user_id=user_id, email_address=email)
        db.add(account)
    account.email_address = email
    account.access_token_encrypted = encrypt_text(str(tokens["access_token"]))
    if tokens.get("refresh_token"):
        account.refresh_token_encrypted = encrypt_text(str(tokens["refresh_token"]))
    seconds = expires_in(tokens) or 0
    account.token_expires_at = now() + timedelta(seconds=max(seconds - 60, 0))
    account.scopes = str(tokens.get("scope") or "https://www.googleapis.com/auth/gmail.readonly")[:300]
    account.status = "connected"
    account.updated_at = now()
    db.commit()


def _store_scan(db: Session, user_id, result: dict) -> None:
    row = db.scalar(select(GmailScan).where(GmailScan.user_id == user_id, GmailScan.gmail_message_id == result["gmail_message_id"]))
    if row is None:
        row = GmailScan(user_id=user_id, gmail_message_id=result["gmail_message_id"])
        db.add(row)
    row.sender = result["sender"]
    row.subject = result["subject"]
    row.received_at = result["received_at"]
    row.risk_score = result["risk_score"]
    row.verdict = result["verdict"]
    row.reasons = json.dumps(result["reasons"])
    row.suspicious_urls = json.dumps(result["suspicious_urls"])
    row.providers = json.dumps(result["providers"])
    row.recommendation = result["recommendation"][:300]
    row.scanned_at = now()


def _public_result(result: dict) -> dict:
    received = result["received_at"]
    return {
        "id": result["gmail_message_id"],
        "sender": result["sender"],
        "subject": result["subject"],
        "received_at": received.isoformat() if received else None,
        "risk_score": result["risk_score"],
        "verdict": result["verdict"],
        "reasons": result["reasons"],
        "suspicious_urls": result["suspicious_urls"],
        "providers": result["providers"],
        "attachments": [{"filename": item["filename"], "mime_type": item["mime_type"], "size": item["size"]} for item in result["attachments"]],
        "recommendation": result["recommendation"],
        "scanned": True,
    }


def _account(db: Session, user_id) -> GmailAccount | None:
    return db.scalar(select(GmailAccount).where(GmailAccount.user_id == user_id))


def _mark_revoked(db: Session, user_id) -> None:
    account = _account(db, user_id)
    if account is None:
        return
    account.status = "revoked"
    account.access_token_encrypted = ""
    account.refresh_token_encrypted = None
    db.commit()


def _page(message: str) -> str:
    body = escape(message)
    return f"<!doctype html><html><head><meta charset='utf-8'><title>Cyber Sense</title></head><body><p>{body}</p></body></html>"
