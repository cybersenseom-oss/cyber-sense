from __future__ import annotations

from datetime import datetime, timezone

from sqlalchemy import select
from sqlalchemy.exc import IntegrityError
from sqlalchemy.orm import Session

from app.models import ExternalNews as NewsArticle
from app.models import IntelSync, SecurityVulnerability as Vulnerability
from app.services.intel.dedupe import existing_article
from app.services.intel.textutil import classify, detect_language, fingerprint, news_severity, normalize_url, safe_image
from app.services.intel.translation import translate


def now() -> datetime:
    return datetime.now(timezone.utc)


def save_article(db: Session, item: dict, *, source_name: str, source_url: str, source_kind: str, default_category: str | None) -> bool:
    if existing_article(db, item.get("url") or "", item.get("title") or "") is not None:
        return False
    normalized = normalize_url(item.get("url") or "")
    title = (item.get("title") or "").strip()
    if normalized is None or not title:
        return False
    description = item.get("description") or ""
    language = item.get("language") or detect_language(f"{title} {description}")
    category = classify(title, description, default_category)
    if category is None:
        return False
    translated_title, translated_summary = translate(title, description, language)
    try:
        with db.begin_nested():
            db.add(
                NewsArticle(
                    title=title,
                    description=description,
                    original_language=language,
                    translated_title=translated_title,
                    translated_summary=translated_summary,
                    source_name=source_name[:80],
                    source_url=source_url[:500],
                    article_url=(item.get("url") or "")[:1000],
                    normalized_url=normalized[:1000],
                    fingerprint=fingerprint(title),
                    image_url=safe_image(item.get("image_url") or ""),
                    category=category,
                    severity=news_severity(category),
                    published_at=item.get("published_at"),
                    fetched_at=now(),
                    updated_at=now(),
                )
            )
            db.flush()
    except IntegrityError:
        return False
    return True


def save_vulnerability(db: Session, item: dict, *, exploited: bool = False) -> Vulnerability:
    row = db.scalar(select(Vulnerability).where(Vulnerability.cve_id == item["cve_id"]))
    if row is None:
        row = Vulnerability(cve_id=item["cve_id"], created_at=now())
        db.add(row)
    if item.get("description") and (not row.description or not exploited):
        row.description = item["description"]
    if item.get("cvss_score") is not None:
        row.cvss_score = item["cvss_score"]
    if item.get("cvss_severity"):
        row.cvss_severity = item["cvss_severity"]
    if exploited:
        row.is_known_exploited = True
    if item.get("ransomware_use"):
        row.ransomware_use = item["ransomware_use"]
    if item.get("vendor"):
        row.vendor = item["vendor"]
    if item.get("product"):
        row.product = item["product"]
    if item.get("published_at") and row.published_at is None:
        row.published_at = item["published_at"]
    if item.get("last_modified"):
        row.last_modified = item["last_modified"]
    row.updated_at = now()
    return row


def apply_epss(db: Session, scores: dict[str, dict]) -> int:
    if not scores:
        return 0
    rows = db.scalars(select(Vulnerability).where(Vulnerability.cve_id.in_(list(scores)))).all()
    updated = 0
    for row in rows:
        data = scores.get(row.cve_id)
        if not data:
            continue
        row.epss_score = data["epss_score"]
        row.epss_percentile = data["epss_percentile"]
        row.epss_updated_at = now()
        row.updated_at = now()
        updated += 1
    return updated


def mark_sync(db: Session, source: str, status: str, detail: str, success: bool) -> None:
    row = db.get(IntelSync, source)
    if row is None:
        row = IntelSync(source=source)
        db.add(row)
    row.last_attempt_at = now()
    row.status = status
    row.detail = detail[:300]
    if success:
        row.last_success_at = now()


def duplicate_urls(db: Session) -> int:
    rows = db.scalars(select(NewsArticle.normalized_url)).all()
    return len(rows) - len(set(rows))
