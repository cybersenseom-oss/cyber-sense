"""Gmail routes. Access and refresh tokens are never included in a response."""

from __future__ import annotations

import re
import time
from fastapi import APIRouter, Depends, Request
from fastapi.responses import HTMLResponse, RedirectResponse
from pydantic import BaseModel, Field, field_validator
from sqlalchemy.orm import Session

from app.api.deps import get_current
from app.core.database import get_db
from app.core.errors import AppError
from app.services.gmail.service import (
    connect_start,
    disconnect,
    finish_callback,
    get_message,
    inbox,
    permissions_explained,
    scan_messages,
    status_for,
    stored_scans,
)

router = APIRouter()
_HITS: dict[str, list[float]] = {}
_DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")


class ScanBody(BaseModel):
    message_ids: list[str] = Field(default_factory=list, max_length=20)
    query: str = Field(default="", max_length=120)
    limit: int = Field(default=2, ge=1, le=10)

    @field_validator("message_ids")
    @classmethod
    def _message_ids(cls, value: list[str]) -> list[str]:
        cleaned: list[str] = []
        for item in value[:20]:
            text = (item or "").strip()
            if not text or len(text) > 128 or not re.fullmatch(r"[A-Za-z0-9_\-]+", text):
                raise ValueError("Invalid Gmail message id")
            cleaned.append(text)
        return cleaned

    @field_validator("query")
    @classmethod
    def _query(cls, value: str) -> str:
        return (value or "").strip()[:120]


def _limit(user_id, cap: int) -> None:
    moment = time.monotonic()
    recent = [item for item in _HITS.get(str(user_id), []) if moment - item < 60]
    if len(recent) >= cap:
        raise AppError("TOO_MANY_ATTEMPTS", "Too many requests. Wait a minute and try again.", 429)
    recent.append(moment)
    _HITS[str(user_id)] = recent


def _gmail_query(q: str, after: str, before: str) -> str:
    parts = []
    if q.strip():
        parts.append(q.strip()[:120])
    for label, value in (("after", after), ("before", before)):
        if not value:
            continue
        if not _DATE.match(value):
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        parts.append(f"{label}:{value.replace('-', '/')}")
    return " ".join(parts)


@router.get("/gmail/connect")
def gmail_connect(request: Request, reconnect: bool = False, current=Depends(get_current), db: Session = Depends(get_db)):
    _limit(current.user.id, 20)
    started = connect_start(db, current.user, reconnect=reconnect)
    # JSON clients (Flutter) receive the permission explanation before opening Google.
    if "application/json" in request.headers.get("accept", ""):
        return started
    return RedirectResponse(started["authorization_url"], status_code=302)


@router.get("/gmail/permissions")
def gmail_permissions(current=Depends(get_current)) -> dict:
    _limit(current.user.id, 60)
    return permissions_explained()


@router.get("/gmail/callback", response_class=HTMLResponse)
def gmail_callback(state: str = "", code: str = "", error: str = "", db: Session = Depends(get_db)) -> HTMLResponse:
    page = finish_callback(db, state, code, error)
    return HTMLResponse(page)


@router.get("/gmail/status")
def gmail_status(current=Depends(get_current), db: Session = Depends(get_db)) -> dict:
    _limit(current.user.id, 60)
    return status_for(db, current.user)


@router.get("/gmail/emails")
def gmail_emails(
    page_token: str = "",
    q: str = "",
    after: str = "",
    before: str = "",
    limit: int = 10,
    current=Depends(get_current),
    db: Session = Depends(get_db),
) -> dict:
    _limit(current.user.id, 30)
    if limit < 1 or limit > 10:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    return inbox(db, current.user, page_token=page_token, query=_gmail_query(q, after, before), limit=limit)


@router.get("/gmail/emails/{message_id}")
def gmail_email(message_id: str, current=Depends(get_current), db: Session = Depends(get_db)) -> dict:
    _limit(current.user.id, 30)
    return get_message(db, current.user, message_id)


@router.get("/gmail/scans")
def gmail_scans(current=Depends(get_current), db: Session = Depends(get_db)) -> dict:
    _limit(current.user.id, 60)
    return stored_scans(db, current.user)


@router.post("/gmail/scan")
def gmail_scan(body: ScanBody, current=Depends(get_current), db: Session = Depends(get_db)) -> dict:
    _limit(current.user.id, 10)
    if body.limit < 1 or body.limit > 3 or len(body.message_ids) > 3:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    return scan_messages(db, current.user, message_ids=body.message_ids, query=_gmail_query(body.query, "", ""), limit=body.limit)


@router.post("/gmail/disconnect")
def gmail_disconnect(current=Depends(get_current), db: Session = Depends(get_db)) -> dict:
    _limit(current.user.id, 20)
    disconnect(db, current.user)
    return {"disconnected": True}
