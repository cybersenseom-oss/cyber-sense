from __future__ import annotations

import logging

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.models import Vulnerability
from app.services.intel.epss import EpssError, scores
from app.services.intel.gnews import GNewsError, configured, search
from app.services.intel.hackernews import HackerNewsError, stories
from app.services.intel.http import FetchError, fetch
from app.services.intel.kev import KevError, catalog
from app.services.intel.nvd import NvdError, latest
from app.services.intel.rss import feeds, parse_feed
from app.services.intel.store import apply_epss, mark_sync, save_article, save_vulnerability
from app.services.intel.textutil import classify

logger = logging.getLogger(__name__)


def sync_rss(db: Session) -> str:
    saved = 0
    failed = []
    for feed in feeds():
        try:
            body, _content_type = fetch(feed["url"], cache_seconds=800)
            items = parse_feed(body.decode("utf-8", "replace"))
        except FetchError:
            failed.append(feed["name"])
            continue
        for item in items:
            if save_article(db, item, source_name=feed["name"], source_url=feed["url"], source_kind=feed["kind"], default_category=feed["default"]):
                saved += 1
    detail = f"saved {saved}" + (f"; unavailable {', '.join(failed)}" if failed else "")
    status = "error" if failed and saved == 0 else "partial" if failed else "ok"
    mark_sync(db, "rss", status, detail, success=status != "error")
    db.commit()
    logger.info("intel rss %s", detail)
    return detail


def sync_gnews(db: Session) -> str:
    if not configured():
        mark_sync(db, "gnews", "unconfigured", "GNEWS_API_KEY is not set", success=False)
        db.commit()
        return "unconfigured"
    saved = 0
    try:
        batches = [
            ("cybersecurity", "en", "cyber", "cybersecurity"),
            ("الأمن السيبراني", "ar", "cyber", "cybersecurity"),
        ]
        for query, language, kind, default in batches:
            for item in search(query, language):
                if save_article(db, item, source_name=item["source_name"], source_url=item["source_url"], source_kind=kind, default_category=default):
                    saved += 1
    except GNewsError as exc:
        mark_sync(db, "gnews", "error", exc.reason, success=False)
        db.commit()
        logger.info("intel gnews error reason=%s", exc.reason)
        return exc.reason
    mark_sync(db, "gnews", "ok", f"saved {saved}", success=True)
    db.commit()
    return f"saved {saved}"


def sync_hackernews(db: Session) -> str:
    saved = 0
    try:
        items = stories("top", 30) + stories("new", 15)
    except HackerNewsError as exc:
        mark_sync(db, "hackernews", "error", exc.reason, success=False)
        db.commit()
        return exc.reason
    for item in items:
        if classify(item["title"], item["description"], None) is None:
            continue
        if save_article(db, item, source_name="Hacker News", source_url="https://news.ycombinator.com", source_kind="technology", default_category=None):
            saved += 1
    mark_sync(db, "hackernews", "ok", f"saved {saved}", success=True)
    db.commit()
    return f"saved {saved}"


def sync_nvd(db: Session) -> str:
    try:
        items = latest(20)
    except NvdError as exc:
        mark_sync(db, "nvd", "error", exc.reason, success=False)
        db.commit()
        return exc.reason
    for item in items:
        save_vulnerability(db, item)
    mark_sync(db, "nvd", "ok", f"upserted {len(items)}", success=True)
    db.commit()
    return f"upserted {len(items)}"


def sync_kev(db: Session) -> str:
    try:
        items = catalog()
    except KevError as exc:
        mark_sync(db, "kev", "error", exc.reason, success=False)
        db.commit()
        return exc.reason
    for item in items:
        save_vulnerability(db, item, exploited=True)
    mark_sync(db, "kev", "ok", f"upserted {len(items)}", success=True)
    db.commit()
    return f"upserted {len(items)}"


def sync_epss(db: Session) -> str:
    identifiers = list(db.scalars(select(Vulnerability.cve_id).order_by(Vulnerability.updated_at.desc()).limit(100)))
    if not identifiers:
        mark_sync(db, "epss", "ok", "no cves yet", success=True)
        db.commit()
        return "no cves yet"
    try:
        found = scores(identifiers)
    except EpssError as exc:
        mark_sync(db, "epss", "error", exc.reason, success=False)
        db.commit()
        return exc.reason
    updated = apply_epss(db, found)
    mark_sync(db, "epss", "ok", f"updated {updated}; missing {len(identifiers) - updated}", success=True)
    db.commit()
    return f"updated {updated}"


JOBS = {
    "rss": sync_rss,
    "gnews": sync_gnews,
    "hackernews": sync_hackernews,
    "nvd": sync_nvd,
    "kev": sync_kev,
    "epss": sync_epss,
}
