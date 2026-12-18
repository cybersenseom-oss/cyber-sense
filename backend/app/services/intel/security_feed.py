from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import String, case, cast, func, literal, or_, select, union_all
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.core.logging import log_security_event
from app.models import AuditLog, ExternalNews, SecurityNews, User
from app.services.accounts import has_permission
from app.services.audit_privacy import sanitize_audit_metadata
from app.services.intel.textutil import CATEGORIES, classify, detect_language
from app.services.intel.translation import translate_for_display

_CYBER = ("ransomware", "zero_day", "phishing", "malware", "data_breaches", "vulnerabilities", "cyber_attacks", "cybersecurity")
_TECH = ("artificial_intelligence", "technology", "software", "privacy", "networking")
_CATEGORY_WORDS = {
    "artificial_intelligence": ("artificial intelligence", " ai ", "ذكاء"),
    "cybersecurity": ("cyber", "أمن", "سيبر"),
    "technology": ("technology", "تقنية", "تكنولوجيا"),
    "vulnerabilities": ("vulnerabilit", "cve-", "ثغر"),
    "malware": ("malware", "خبيث"),
    "ransomware": ("ransomware", "فدية"),
    "phishing": ("phishing", "تصيد"),
}


def assert_news_admin(user: User) -> None:
    if not has_permission(user, "users.update"):
        raise AppError("FORBIDDEN", "You do not have access to this action", 403)


def create_admin_news(db: Session, user: User, title: str, content: str) -> SecurityNews:
    assert_news_admin(user)
    title = title.strip()
    content = content.strip()
    if not title or not content or len(title) > 200 or len(content) > 8000:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    row = SecurityNews(title=title, content=content, created_by=user.id, updated_at=_now())
    db.add(row)
    db.flush()
    _audit(db, user.id, "news.create", str(row.id))
    db.commit()
    db.refresh(row)
    return row


def update_admin_news(db: Session, user: User, news_id, title: str | None, content: str | None) -> SecurityNews:
    assert_news_admin(user)
    row = db.get(SecurityNews, news_id)
    if row is None:
        raise AppError("UNKNOWN", "Administrator news was not found", 404)
    if title is not None:
        title = title.strip()
        if not title or len(title) > 200:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        row.title = title
    if content is not None:
        content = content.strip()
        if not content or len(content) > 8000:
            raise AppError("VALIDATION", "Check the submitted fields", 422)
        row.content = content
    row.updated_at = _now()
    _audit(db, user.id, "news.update", str(row.id))
    db.commit()
    db.refresh(row)
    return row


def delete_admin_news(db: Session, user: User, news_id) -> None:
    assert_news_admin(user)
    if db.get(ExternalNews, news_id) is not None:
        raise AppError("FORBIDDEN", "External news cannot be changed here", 403)
    row = db.get(SecurityNews, news_id)
    if row is None:
        raise AppError("UNKNOWN", "Administrator news was not found", 404)
    _audit(db, user.id, "news.delete", str(row.id))
    db.delete(row)
    db.commit()


def _audit(db: Session, actor_id, action: str, news_id: str) -> None:
    db.add(
        AuditLog(
            actor_user_id=actor_id,
            action=action,
            target_type="news",
            target_id=news_id[:64],
            metadata_json=sanitize_audit_metadata({}),
        )
    )
    log_security_event(
        "ADMIN_ACTION",
        "admin_action action=%s" % action,
        action=action,
        target_type="news",
        target_id=news_id[:64],
        actor_present=actor_id is not None,
    )


def feed(
    db: Session,
    *,
    source_type: str = "all",
    category: str | None = None,
    language: str | None = None,
    search: str | None = None,
    page: int = 1,
    limit: int = 20,
    sort: str = "newest",
) -> tuple[list[dict], int]:
    if source_type not in {"all", "admin", "external"} or sort not in {"newest", "oldest"} or page < 1 or limit < 1 or limit > 50:
        raise AppError("VALIDATION", "Check the submitted fields", 422)
    if category and category not in CATEGORIES and category not in {"cyber", "technology"}:
        raise AppError("VALIDATION", "Check the category", 422)
    if language and language not in {"ar", "en"}:
        raise AppError("VALIDATION", "Check the language", 422)
    parts = []
    if source_type in {"all", "admin"}:
        parts.append(_admin_query(category, search))
    if source_type in {"all", "external"}:
        parts.append(_external_query(category, search))
    if not parts:
        return [], 0
    combined = union_all(*parts).subquery()
    total = int(db.scalar(select(func.count()).select_from(combined)) or 0)
    order = combined.c.published_at.asc() if sort == "oldest" else combined.c.published_at.desc()
    rows = db.execute(select(combined).order_by(order.nulls_last()).offset((page - 1) * limit).limit(limit)).mappings().all()
    return _present([dict(row) for row in rows], language), total


_DISPLAY: dict[tuple[str, str, str], tuple[str, str]] = {}


def _present(rows: list[dict], language: str | None) -> list[dict]:
    if language not in {"ar", "en"}:
        return [_clean(item) for item in rows]
    pending = []
    for item in rows:
        original = item.get("original_language") or "en"
        if language == original:
            continue
        cached_title = item.get("translated_title")
        if cached_title:
            item["title"] = cached_title
            if item.get("translated_summary"):
                item["description"] = item["translated_summary"]
            continue
        key = (str(item.get("id")), language, str(item.get("title") or ""))
        saved = _DISPLAY.get(key)
        if saved:
            item["title"] = saved[0]
            if saved[1]:
                item["description"] = saved[1]
            continue
        pending.append((key, item))
    if pending:
        from concurrent.futures import ThreadPoolExecutor

        def run(pair):
            key, item = pair
            return key, translate_for_display(str(item.get("title") or ""), str(item.get("description") or ""), str(item.get("original_language") or "en"), language)

        with ThreadPoolExecutor(max_workers=4) as pool:
            for key, translated in pool.map(run, pending):
                new_title, new_summary = translated
                if not new_title:
                    continue
                _DISPLAY[key] = (new_title, new_summary or "")
                for item in rows:
                    if (str(item.get("id")), language, str(item.get("title") or "")) == key:
                        item["title"] = new_title
                        if new_summary:
                            item["description"] = new_summary
                        break
    return [_clean(item) for item in rows]


def _clean(item: dict) -> dict:
    item.pop("translated_title", None)
    item.pop("translated_summary", None)
    return item


def _admin_query(category: str | None, search: str | None):
    text = func.concat(SecurityNews.title, " ", SecurityNews.content)
    language_label = case((text.op("~")(r"[\u0600-\u06FF]"), literal("ar")), else_=literal("en"))
    filters = []
    if category:
        filters.append(_admin_category(text, category))
    if search:
        filters.append(text.ilike(f"%{search[:80]}%"))
    return select(
        cast(SecurityNews.id, String).label("id"),
        SecurityNews.title.label("title"),
        SecurityNews.content.label("description"),
        literal("Cyber Sense").label("source_name"),
        language_label.label("original_language"),
        literal("admin").label("category"),
        SecurityNews.created_at.label("published_at"),
        literal("admin").label("source_type"),
        cast(literal(None), String).label("article_url"),
        cast(literal(None), String).label("image_url"),
        cast(SecurityNews.created_by, String).label("created_by"),
        cast(literal(None), String).label("translated_title"),
        cast(literal(None), String).label("translated_summary"),
    ).where(*filters)


def _external_query(category: str | None, search: str | None):
    filters = []
    if category == "cyber":
        filters.append(ExternalNews.category.in_(_CYBER))
    elif category == "technology":
        filters.append(ExternalNews.category.in_(_TECH))
    elif category:
        filters.append(ExternalNews.category == category)
    if search:
        like = f"%{search[:80]}%"
        filters.append(or_(ExternalNews.title.ilike(like), ExternalNews.description.ilike(like), ExternalNews.translated_title.ilike(like), ExternalNews.translated_summary.ilike(like)))
    return select(
        cast(ExternalNews.id, String).label("id"),
        ExternalNews.title.label("title"),
        ExternalNews.description.label("description"),
        ExternalNews.source_name.label("source_name"),
        ExternalNews.original_language.label("original_language"),
        ExternalNews.category.label("category"),
        func.coalesce(ExternalNews.published_at, ExternalNews.created_at).label("published_at"),
        literal("external").label("source_type"),
        ExternalNews.article_url.label("article_url"),
        ExternalNews.image_url.label("image_url"),
        cast(literal(None), String).label("created_by"),
        cast(ExternalNews.translated_title, String).label("translated_title"),
        cast(ExternalNews.translated_summary, String).label("translated_summary"),
    ).where(*filters)


def _admin_category(text, category: str):
    if category == "cyber":
        words = tuple(word for name in _CYBER if name in _CATEGORY_WORDS for word in _CATEGORY_WORDS[name])
    elif category == "technology":
        words = _CATEGORY_WORDS["technology"] + _CATEGORY_WORDS["artificial_intelligence"]
    else:
        words = _CATEGORY_WORDS.get(category, (category.replace("_", " "),))
    return or_(*[text.ilike(f"%{word.strip()}%") for word in words if word.strip()])


def copy_collected_rows(db: Session) -> None:
    from app.models import NewsArticle, Vulnerability
    from app.models import SecurityVulnerability

    if db.scalar(select(func.count()).select_from(ExternalNews)) == 0:
        for row in db.scalars(select(NewsArticle)).all():
            db.add(
                ExternalNews(
                    title=row.title,
                    description=row.description,
                    original_language=row.original_language,
                    translated_title=row.translated_title,
                    translated_summary=row.translated_summary,
                    source_name=row.source_name,
                    source_url=row.source_url,
                    article_url=row.article_url,
                    normalized_url=row.normalized_url,
                    fingerprint=row.fingerprint,
                    image_url=row.image_url,
                    category=row.category,
                    severity=row.severity,
                    published_at=row.published_at,
                    fetched_at=row.fetched_at,
                    created_at=row.created_at,
                    updated_at=row.updated_at,
                )
            )
    if db.scalar(select(func.count()).select_from(SecurityVulnerability)) == 0:
        for row in db.scalars(select(Vulnerability)).all():
            db.add(
                SecurityVulnerability(
                    cve_id=row.cve_id,
                    description=row.description,
                    cvss_score=row.cvss_score,
                    cvss_severity=row.cvss_severity,
                    epss_score=row.epss_score,
                    epss_percentile=row.epss_percentile,
                    epss_updated_at=row.epss_updated_at,
                    is_known_exploited=row.is_known_exploited,
                    ransomware_use=row.ransomware_use,
                    vendor=row.vendor,
                    product=row.product,
                    published_at=row.published_at,
                    last_modified=row.last_modified,
                    created_at=row.created_at,
                    updated_at=row.updated_at,
                )
            )
    db.commit()


def _now() -> datetime:
    return datetime.now(timezone.utc)


def described_language(title: str, content: str) -> str:
    return detect_language(f"{title} {content}")


def described_category(title: str, content: str) -> str | None:
    return classify(title, content, None)
