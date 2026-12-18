from __future__ import annotations

from datetime import datetime, timezone
from email.utils import parsedate_to_datetime

from defusedxml import ElementTree as ET

from app.services.intel.textutil import plain_text

_FEEDS = (
    {"name": "BleepingComputer", "url": "https://www.bleepingcomputer.com/feed/", "kind": "cyber", "default": "cybersecurity"},
    {"name": "The Hacker News", "url": "https://feeds.feedburner.com/TheHackersNews", "kind": "cyber", "default": "cybersecurity"},
    {"name": "Krebs on Security", "url": "https://krebsonsecurity.com/feed/", "kind": "cyber", "default": "cybersecurity"},
    {"name": "SecurityWeek", "url": "https://www.securityweek.com/feed/", "kind": "cyber", "default": "cybersecurity"},
    {"name": "CISA Advisories", "url": "https://www.cisa.gov/cybersecurity-advisories/all.xml", "kind": "cyber", "default": "vulnerabilities"},
    {"name": "TechCrunch", "url": "https://techcrunch.com/feed/", "kind": "technology", "default": "technology"},
    {"name": "The Verge", "url": "https://www.theverge.com/rss/index.xml", "kind": "technology", "default": "technology"},
    {"name": "Ars Technica", "url": "https://feeds.arstechnica.com/arstechnica/index", "kind": "technology", "default": "technology"},
    {"name": "MIT Technology Review", "url": "https://www.technologyreview.com/feed/", "kind": "technology", "default": "technology"},
    {"name": "البوابة العربية للأخبار التقنية", "url": "https://aitnews.com/feed/", "kind": "technology", "default": "technology"},
)


def feeds() -> tuple[dict, ...]:
    return _FEEDS


def parse_feed(xml_text: str) -> list[dict]:
    try:
        root = ET.fromstring(xml_text)
    except ET.ParseError:
        return []
    items = root.findall(".//item")
    atom = "{http://www.w3.org/2005/Atom}"
    if not items:
        items = root.findall(f".//{atom}entry")
    articles = []
    for item in items:
        title = plain_text(_text(item, "title") or _text(item, f"{atom}title"), 300)
        link = _link(item, atom)
        if not title or not link:
            continue
        description = plain_text(_text(item, "description") or _text(item, f"{atom}summary") or _text(item, f"{atom}content"), 1200)
        published = _when(_text(item, "pubDate") or _text(item, f"{atom}published") or _text(item, f"{atom}updated"))
        image = _image(item)
        articles.append({"title": title, "description": description, "url": link, "image_url": image, "published_at": published})
    return articles


def _text(item: ET.Element, name: str) -> str:
    node = item.find(name)
    if node is None or node.text is None:
        return ""
    return node.text


def _link(item: ET.Element, atom: str) -> str:
    direct = _text(item, "link") or _text(item, "guid")
    if direct.startswith("http"):
        return direct.strip()
    for node in item.findall(f"{atom}link"):
        href = (node.attrib.get("href") or "").strip()
        rel = node.attrib.get("rel", "alternate")
        if href.startswith("http") and rel != "self":
            return href
    return ""


def _image(item: ET.Element) -> str:
    media = item.find("{http://search.yahoo.com/mrss/}content")
    if media is not None and (media.attrib.get("url") or "").startswith("https://"):
        return media.attrib["url"]
    enclosure = item.find("enclosure")
    if enclosure is not None and (enclosure.attrib.get("url") or "").startswith("https://"):
        return enclosure.attrib["url"]
    return ""


def _when(value: str) -> datetime | None:
    text = (value or "").strip()
    if not text:
        return None
    try:
        parsed = parsedate_to_datetime(text)
    except (TypeError, ValueError):
        parsed = None
    if parsed is None:
        try:
            parsed = datetime.fromisoformat(text.replace("Z", "+00:00"))
        except ValueError:
            return None
    if parsed.tzinfo is None:
        parsed = parsed.replace(tzinfo=timezone.utc)
    return parsed
