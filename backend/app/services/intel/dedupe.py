from __future__ import annotations

from sqlalchemy import or_, select
from sqlalchemy.orm import Session

from app.models import ExternalNews as NewsArticle
from app.services.intel.textutil import fingerprint, normalize_url


def existing_article(db: Session, url: str, title: str) -> NewsArticle | None:
    normalized = normalize_url(url)
    if normalized is None or not title.strip():
        return None
    return db.scalar(select(NewsArticle).where(or_(NewsArticle.normalized_url == normalized, NewsArticle.fingerprint == fingerprint(title))))
