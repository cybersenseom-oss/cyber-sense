from __future__ import annotations

from datetime import datetime

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app.core.errors import AppError
from app.models import IntelSync, NewsArticle, Vulnerability
from app.services.intel.rss import feeds
from app.services.intel.textutil import CATEGORIES, valid_cve

_SEVERITY = {"critical", "high", "medium", "low", "info", "CRITICAL", "HIGH", "MEDIUM", "LOW", "NONE"}


def articles(db: Session, *, page: int, page_size: int, category: str | None, language: str | None, source: str | None, severity: str | None, query: str | None, date_from: datetime | None, date_to: datetime | None, sort: str, group: str | None = None) -> tuple[list[NewsArticle], int]:
    filters = _article_filters(category, language, source, severity, query, date_from, date_to, group)
    total = int(db.scalar(select(func.count()).select_from(NewsArticle).where(*filters)) or 0)
    order = NewsArticle.published_at.asc() if sort == "oldest" else NewsArticle.published_at.desc()
    rows = db.scalars(select(NewsArticle).where(*filters).order_by(order.nulls_last(), NewsArticle.created_at.desc()).offset((page - 1) * page_size).limit(page_size)).all()
    return list(rows), total


def article(db: Session, article_id) -> NewsArticle:
    row = db.get(NewsArticle, article_id)
    if row is None:
        raise AppError("UNKNOWN", "Article was not found", 404)
    return row


def vulnerabilities(db: Session, *, page: int, page_size: int, severity: str | None, query: str | None, exploited: bool | None) -> tuple[list[Vulnerability], int]:
    filters = []
    if severity:
        filters.append(Vulnerability.cvss_severity == severity.upper())
    if exploited is not None:
        filters.append(Vulnerability.is_known_exploited == exploited)
    if query:
        like = f"%{query[:80]}%"
        filters.append(or_(Vulnerability.cve_id.ilike(like), Vulnerability.description.ilike(like), Vulnerability.vendor.ilike(like), Vulnerability.product.ilike(like)))
    total = int(db.scalar(select(func.count()).select_from(Vulnerability).where(*filters)) or 0)
    rows = db.scalars(select(Vulnerability).where(*filters).order_by(Vulnerability.published_at.desc().nulls_last(), Vulnerability.cve_id.desc()).offset((page - 1) * page_size).limit(page_size)).all()
    return list(rows), total


def vulnerability(db: Session, cve_id: str) -> Vulnerability:
    cleaned = valid_cve(cve_id)
    if cleaned is None:
        raise AppError("VALIDATION", "Check the CVE identifier", 422)
    row = db.scalar(select(Vulnerability).where(Vulnerability.cve_id == cleaned))
    if row is None:
        raise AppError("UNKNOWN", "Vulnerability was not found", 404)
    return row


def statistics(db: Session) -> dict:
    cyber_categories = ("ransomware", "zero_day", "phishing", "malware", "data_breaches", "vulnerabilities", "cyber_attacks", "cybersecurity")
    tech_categories = ("artificial_intelligence", "technology", "software", "privacy", "networking")
    return {
        "articles": int(db.scalar(select(func.count()).select_from(NewsArticle)) or 0),
        "cybersecurity": int(db.scalar(select(func.count()).select_from(NewsArticle).where(NewsArticle.category.in_(cyber_categories))) or 0),
        "technology": int(db.scalar(select(func.count()).select_from(NewsArticle).where(NewsArticle.category.in_(tech_categories))) or 0),
        "vulnerabilities": int(db.scalar(select(func.count()).select_from(Vulnerability)) or 0),
        "known_exploited": int(db.scalar(select(func.count()).select_from(Vulnerability).where(Vulnerability.is_known_exploited.is_(True))) or 0),
        "sources": [feed["name"] for feed in feeds()] + ["GNews", "Hacker News"],
        "categories": list(CATEGORIES),
        "providers": [
            {"source": row.source, "status": row.status, "detail": row.detail, "last_success_at": row.last_success_at, "last_attempt_at": row.last_attempt_at}
            for row in db.scalars(select(IntelSync).order_by(IntelSync.source)).all()
        ],
    }


def _article_filters(category, language, source, severity, query, date_from, date_to, group=None):
    filters = []
    cyber = ("ransomware", "zero_day", "phishing", "malware", "data_breaches", "vulnerabilities", "cyber_attacks", "cybersecurity")
    tech = ("artificial_intelligence", "technology", "software", "privacy", "networking")
    if group == "cyber":
        filters.append(NewsArticle.category.in_(cyber))
    elif group == "technology":
        filters.append(NewsArticle.category.in_(tech))
    elif group:
        raise AppError("VALIDATION", "Check the category", 422)
    if category:
        if category not in CATEGORIES:
            raise AppError("VALIDATION", "Check the category", 422)
        filters.append(NewsArticle.category == category)
    if language:
        if language not in {"ar", "en"}:
            raise AppError("VALIDATION", "Check the language", 422)
        filters.append(NewsArticle.original_language == language)
    if source:
        filters.append(NewsArticle.source_name == source[:80])
    if severity:
        if severity.lower() not in {item.lower() for item in _SEVERITY}:
            raise AppError("VALIDATION", "Check the severity", 422)
        filters.append(NewsArticle.severity == severity.lower())
    if query:
        like = f"%{query[:80]}%"
        filters.append(or_(NewsArticle.title.ilike(like), NewsArticle.description.ilike(like)))
    if date_from:
        filters.append(NewsArticle.published_at >= date_from)
    if date_to:
        filters.append(NewsArticle.published_at <= date_to)
    return filters
