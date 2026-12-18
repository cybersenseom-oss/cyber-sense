from __future__ import annotations

import time
from datetime import datetime
from typing import Optional
from uuid import UUID

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app.api.deps import Current, Principal, require, require_consented
from app.core.database import get_db
from app.core.errors import AppError
from app.models import IntelSync
from app.schemas.intel import ArticleList, ArticlePublic, IntelligenceStats, VulnerabilityList, VulnerabilityPublic
from app.services.accounts import now
from app.services.intel.query import article, articles, statistics, vulnerabilities, vulnerability
from app.services.intel.scheduler import run_job
from app.services.intel.sync import JOBS

router = APIRouter()
_HITS: dict[str, list[float]] = {}


def _limit(principal: Principal) -> None:
    identity = str(principal.user.id if principal.user is not None else principal.guest.id)
    moment = time.monotonic()
    recent = [item for item in _HITS.get(identity, []) if moment - item < 60]
    if len(recent) >= 60:
        raise AppError("TOO_MANY_ATTEMPTS", "Too many requests. Wait a minute and try again.", 429)
    recent.append(moment)
    _HITS[identity] = recent


def _page(page: int, page_size: int) -> None:
    if page < 1 or page_size < 1 or page_size > 50:
        raise AppError("VALIDATION", "Check the page size", 422)


def _articles(db: Session, page: int, page_size: int, category: Optional[str], language: Optional[str], source: Optional[str], severity: Optional[str], q: Optional[str], date_from: Optional[datetime], date_to: Optional[datetime], sort: str, group: Optional[str] = None) -> ArticleList:
    _page(page, page_size)
    if sort not in {"newest", "oldest"}:
        raise AppError("VALIDATION", "Check the sort order", 422)
    rows, total = articles(db, page=page, page_size=page_size, category=category, language=language, source=source, severity=severity, query=q, date_from=date_from, date_to=date_to, sort=sort, group=group)
    return ArticleList(items=[ArticlePublic.model_validate(row, from_attributes=True) for row in rows], page=page, page_size=page_size, total=total)


@router.get("/news", response_model=ArticleList)
def list_news(
    page: int = 1,
    page_size: int = 20,
    category: Optional[str] = None,
    language: Optional[str] = None,
    source: Optional[str] = None,
    severity: Optional[str] = None,
    q: Optional[str] = None,
    date_from: Optional[datetime] = None,
    date_to: Optional[datetime] = None,
    sort: str = "newest",
    group: Optional[str] = None,
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> ArticleList:
    _limit(principal)
    return _articles(db, page, page_size, category, language, source, severity, q, date_from, date_to, sort, group)


@router.get("/news/latest", response_model=ArticleList)
def latest_news(principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> ArticleList:
    _limit(principal)
    return _articles(db, 1, 10, None, None, None, None, None, None, None, "newest")


@router.get("/news/search", response_model=ArticleList)
def search_news(
    q: str = Query(min_length=2, max_length=80),
    page: int = 1,
    page_size: int = 20,
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> ArticleList:
    _limit(principal)
    return _articles(db, page, page_size, None, None, None, None, q, None, None, "newest")


@router.get("/news/sources")
def news_sources(principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> dict:
    _limit(principal)
    stats = statistics(db)
    return {"sources": stats["sources"]}


@router.get("/news/categories")
def news_categories(principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> dict:
    _limit(principal)
    return {"categories": statistics(db)["categories"]}


@router.get("/news/{article_id}", response_model=ArticlePublic)
def get_news(article_id: UUID, principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> ArticlePublic:
    _limit(principal)
    return ArticlePublic.model_validate(article(db, article_id), from_attributes=True)


@router.get("/vulnerabilities", response_model=VulnerabilityList)
def list_vulnerabilities(
    page: int = 1,
    page_size: int = 20,
    severity: Optional[str] = None,
    q: Optional[str] = None,
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> VulnerabilityList:
    _limit(principal)
    _page(page, page_size)
    rows, total = vulnerabilities(db, page=page, page_size=page_size, severity=severity, query=q, exploited=None)
    return VulnerabilityList(items=[VulnerabilityPublic.model_validate(row, from_attributes=True) for row in rows], page=page, page_size=page_size, total=total)


@router.get("/vulnerabilities/search", response_model=VulnerabilityList)
def search_vulnerabilities(
    q: str = Query(min_length=2, max_length=80),
    page: int = 1,
    page_size: int = 20,
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> VulnerabilityList:
    _limit(principal)
    _page(page, page_size)
    rows, total = vulnerabilities(db, page=page, page_size=page_size, severity=None, query=q, exploited=None)
    return VulnerabilityList(items=[VulnerabilityPublic.model_validate(row, from_attributes=True) for row in rows], page=page, page_size=page_size, total=total)


@router.get("/vulnerabilities/kev", response_model=VulnerabilityList)
def known_exploited(
    page: int = 1,
    page_size: int = 20,
    principal: Principal = Depends(require_consented),
    db: Session = Depends(get_db),
) -> VulnerabilityList:
    _limit(principal)
    _page(page, page_size)
    rows, total = vulnerabilities(db, page=page, page_size=page_size, severity=None, query=None, exploited=True)
    return VulnerabilityList(items=[VulnerabilityPublic.model_validate(row, from_attributes=True) for row in rows], page=page, page_size=page_size, total=total)


@router.get("/vulnerabilities/{cve_id}", response_model=VulnerabilityPublic)
def get_vulnerability(cve_id: str, principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> VulnerabilityPublic:
    _limit(principal)
    return VulnerabilityPublic.model_validate(vulnerability(db, cve_id), from_attributes=True)


@router.get("/intelligence/statistics", response_model=IntelligenceStats)
def intelligence_statistics(principal: Principal = Depends(require_consented), db: Session = Depends(get_db)) -> IntelligenceStats:
    _limit(principal)
    return IntelligenceStats.model_validate(statistics(db))


@router.post("/intelligence/sync")
def sync_source(
    source: str = "rss",
    current: Current = Depends(require("users.update")),
    db: Session = Depends(get_db),
) -> dict:
    # Admin-only: guests and regular users must not trigger external fetches.
    _limit(Principal(user=current.user))
    if source not in JOBS:
        raise AppError("VALIDATION", "Check the source", 422)
    row = db.get(IntelSync, source)
    if row is not None and row.last_attempt_at is not None and (now() - row.last_attempt_at).total_seconds() < 120:
        return {"source": source, "result": "cooldown"}
    return {"source": source, "result": run_job(source)}
