import uuid

import pytest
from sqlalchemy import select

from app.core.database import Base, SessionLocal, engine
from app.core.errors import AppError
from app.models import ExternalNews, SecurityNews, User
from app.services.intel.security_feed import create_admin_news, delete_admin_news, feed, update_admin_news
from app.services.intel.textutil import fingerprint


@pytest.fixture()
def db():
    from tests.conftest import ensure_demo_seed

    Base.metadata.create_all(bind=engine)
    session = SessionLocal()
    ensure_demo_seed(session)
    try:
        yield session
    finally:
        session.close()


def _admin(db):
    return db.scalar(select(User).where(User.email == "admin@cybersense.app"))


def _user(db):
    return db.scalar(select(User).where(User.email == "user@cybersense.app"))


def test_unified_feed_keeps_admin_and_external_rows(db):
    admin = _admin(db)
    assert admin is not None
    created = create_admin_news(db, admin, "تنبيه إداري للاختبار", "هذا محتوى عربي من المشرف")
    external = ExternalNews(
        title="English ransomware bulletin 4411",
        description="A ransomware campaign",
        original_language="en",
        source_name="BleepingComputer",
        source_url="https://www.bleepingcomputer.com/feed/",
        article_url="https://www.bleepingcomputer.com/news/4411",
        normalized_url="https://www.bleepingcomputer.com/news/4411",
        fingerprint=fingerprint("English ransomware bulletin 4411"),
        category="ransomware",
        published_at=created.created_at,
        fetched_at=created.created_at,
    )
    db.add(external)
    db.commit()
    try:
        items, total = feed(db, source_type="all", search="4411", page=1, limit=20)
        assert total >= 1
        assert items[0]["source_type"] == "external"
        arabic, arabic_total = feed(db, source_type="all", language="ar", search="تنبيه إداري للاختبار")
        assert arabic_total == 1
        assert arabic[0]["source_type"] == "admin"
        assert arabic[0]["original_language"] == "ar"
        english, _ = feed(db, source_type="external", language="en", search="4411")
        assert english[0]["source_name"] == "BleepingComputer"
        admin_only, admin_total = feed(db, source_type="admin", search="تنبيه إداري للاختبار")
        assert admin_total == 1
        assert admin_only[0]["article_url"] is None
    finally:
        db.delete(external)
        db.delete(created)
        db.commit()


def test_admin_crud_does_not_change_external_news(db):
    admin = _admin(db)
    user = _user(db)
    created = create_admin_news(db, admin, "Admin bulletin 5522", "Internal note for the team")
    external = ExternalNews(
        title="External only 5522",
        description="Collected item",
        original_language="en",
        source_name="Krebs on Security",
        source_url="https://krebsonsecurity.com/feed/",
        article_url="https://krebsonsecurity.com/5522",
        normalized_url="https://krebsonsecurity.com/5522",
        fingerprint=fingerprint("External only 5522"),
        category="cybersecurity",
        fetched_at=created.created_at,
    )
    db.add(external)
    db.commit()
    external_id = external.id
    try:
        updated = update_admin_news(db, admin, created.id, "Admin bulletin revised", None)
        assert updated.title == "Admin bulletin revised"
        assert db.get(ExternalNews, external_id).title == "External only 5522"
        with pytest.raises(AppError) as denied:
            delete_admin_news(db, admin, external_id)
        assert denied.value.status_code == 403
        assert db.get(ExternalNews, external_id) is not None
        with pytest.raises(AppError) as forbidden:
            create_admin_news(db, user, "Nope", "A user cannot publish")
        assert forbidden.value.status_code == 403
        delete_admin_news(db, admin, created.id)
        assert db.get(SecurityNews, created.id) is None
        assert db.get(ExternalNews, external_id) is not None
    finally:
        leftover = db.get(SecurityNews, created.id)
        if leftover is not None:
            db.delete(leftover)
        row = db.get(ExternalNews, external_id)
        if row is not None:
            db.delete(row)
        db.commit()


def test_reading_language_does_not_hide_or_edit_rows(db, monkeypatch):
    from app.services.intel import security_feed

    security_feed._DISPLAY.clear()
    monkeypatch.setattr(
        "app.services.intel.security_feed.translate_for_display",
        lambda title, description, source, target: (f"{target}:{title}", f"{target}:{description}"),
    )
    admin = _admin(db)
    created = create_admin_news(db, admin, "Arabic notice 7733", "تنبيه عربي")
    external = ExternalNews(
        title="English bulletin 7733",
        description="Collected English item",
        original_language="en",
        source_name="SecurityWeek",
        source_url="https://www.securityweek.com/feed/",
        article_url="https://www.securityweek.com/7733",
        normalized_url="https://www.securityweek.com/7733",
        fingerprint=fingerprint("English bulletin 7733"),
        category="cybersecurity",
        fetched_at=created.created_at,
    )
    db.add(external)
    db.commit()
    try:
        arabic, _ = feed(db, language="ar", search="7733")
        english, _ = feed(db, language="en", search="7733")
        assert {item["source_type"] for item in arabic} == {"admin", "external"}
        assert {item["source_type"] for item in english} == {"admin", "external"}
        arabic_external = next(item for item in arabic if item["source_type"] == "external")
        assert arabic_external["title"] == "ar:English bulletin 7733"
        assert "translated_title" not in arabic_external
        stored = db.get(ExternalNews, external.id)
        assert stored.title == "English bulletin 7733"
        assert stored.translated_title is None
        english_external = next(item for item in english if item["source_type"] == "external")
        assert english_external["title"] == "English bulletin 7733"
    finally:
        db.delete(external)
        db.delete(created)
        db.commit()


def test_translation_ignores_quota_warning():
    from app.services.intel.translation import usable_translation

    assert usable_translation("Hello", "MYMEMORY WARNING: YOU USED ALL AVAILABLE FREE TRANSLATIONS FOR TODAY") is False
    assert usable_translation("Hello", "مرحبا") is True


def test_missing_admin_news_is_not_found(db):
    admin = _admin(db)
    with pytest.raises(AppError) as missing:
        update_admin_news(db, admin, uuid.uuid4(), "Missing", "Missing")
    assert missing.value.status_code == 404
