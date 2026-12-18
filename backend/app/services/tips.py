"""Security tips CRUD. Admin mutations require users.update; reads are open to consented callers."""

from __future__ import annotations

from datetime import datetime, timezone
from typing import Optional
from uuid import UUID

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.logging import log_security_event
from app.models import AuditLog, SecurityTip, User
from app.services.accounts import has_permission
from app.services.audit_privacy import sanitize_audit_metadata


def assert_tips_admin(user: User) -> None:
    if not has_permission(user, "users.update"):
        raise AppError("FORBIDDEN", "You do not have access to this action", 403)


def list_tips(db: Session, *, language: Optional[str] = None) -> list[SecurityTip]:
    stmt = select(SecurityTip).order_by(SecurityTip.created_at.desc())
    if language:
        if language not in {"en", "ar"}:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        stmt = stmt.where(SecurityTip.language == language)
    return list(db.scalars(stmt))


def create_tip(db: Session, user: User, *, title: str, body: str, language: str = "en") -> SecurityTip:
    assert_tips_admin(user)
    title = title.strip()
    body = body.strip()
    language = (language or "en").strip().lower()
    if not title or not body or len(title) > 160 or len(body) > 8000 or language not in {"en", "ar"}:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    row = SecurityTip(title=title, body=body, language=language, created_by=user.id, updated_at=_now())
    db.add(row)
    db.flush()
    _audit(db, user.id, "tips.create", str(row.id))
    db.commit()
    db.refresh(row)
    return row


def update_tip(
    db: Session,
    user: User,
    tip_id: UUID,
    *,
    title: Optional[str] = None,
    body: Optional[str] = None,
    language: Optional[str] = None,
) -> SecurityTip:
    assert_tips_admin(user)
    row = db.get(SecurityTip, tip_id)
    if row is None:
        raise AppError("UNKNOWN", "Tip was not found", 404)
    if title is not None:
        title = title.strip()
        if not title or len(title) > 160:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        row.title = title
    if body is not None:
        body = body.strip()
        if not body or len(body) > 8000:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        row.body = body
    if language is not None:
        language = language.strip().lower()
        if language not in {"en", "ar"}:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        row.language = language
    row.updated_at = _now()
    _audit(db, user.id, "tips.update", str(row.id))
    db.commit()
    db.refresh(row)
    return row


def delete_tip(db: Session, user: User, tip_id: UUID) -> None:
    assert_tips_admin(user)
    row = db.get(SecurityTip, tip_id)
    if row is None:
        raise AppError("UNKNOWN", "Tip was not found", 404)
    _audit(db, user.id, "tips.delete", str(row.id))
    db.delete(row)
    db.commit()


def _audit(db: Session, actor_id: UUID, action: str, tip_id: str) -> None:
    db.add(
        AuditLog(
            actor_user_id=actor_id,
            action=action,
            target_type="tip",
            target_id=tip_id[:64],
            metadata_json=sanitize_audit_metadata({}),
        )
    )
    log_security_event(
        "ADMIN_ACTION",
        "admin_action action=%s" % action,
        action=action,
        target_type="tip",
        target_id=tip_id[:64],
        actor_present=True,
    )


_DEFAULT_TIPS = (
    (
        "en",
        "Be careful with emails",
        "Avoid clicking suspicious links or opening unknown attachments.\n\n"
        "Check the full sender address before you trust a message.\n"
        "Leave unexpected files unopened.\n"
        "Verify requests for money or passwords through another channel.",
    ),
    (
        "en",
        "Verify links before you tap",
        "Hover or long-press to preview a link destination.\n\n"
        "Prefer typing known sites yourself.\n"
        "Do not trust shortened links from strangers.\n"
        "Stop if the domain looks misspelled.",
    ),
    (
        "ar",
        "كن حذرًا مع البريد",
        "تجنّب الضغط على الروابط المشبوهة أو فتح المرفقات المجهولة.\n\n"
        "راجع عنوان المرسل كاملًا قبل أن تثق بالرسالة.\n"
        "لا تفتح ملفًا لم تكن تنتظره.\n"
        "تحقق من طلبات المال أو كلمات المرور عبر قناة أخرى.",
    ),
    (
        "ar",
        "تحقق من الروابط قبل الضغط",
        "معاينة الوجهة قبل فتح الرابط.\n\n"
        "اكتب المواقع المعروفة بنفسك عند الإمكان.\n"
        "لا تثق بالروابط المختصرة من غرباء.\n"
        "توقف إذا بدا اسم النطاق مشوّهًا.",
    ),
)


def ensure_default_tips(db: Session) -> None:
    """Idempotent bilingual starter tips when the catalog is empty."""
    existing = db.scalar(select(SecurityTip.id).limit(1))
    if existing is not None:
        return
    moment = _now()
    for language, title, body in _DEFAULT_TIPS:
        db.add(
            SecurityTip(
                title=title,
                body=body,
                language=language,
                created_by=None,
                created_at=moment,
                updated_at=moment,
            )
        )
    db.flush()


def _now() -> datetime:
    return datetime.now(timezone.utc)
