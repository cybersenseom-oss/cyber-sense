"""Read Gmail message metadata in memory. Message bodies are not stored."""

from __future__ import annotations

import base64
import re
from datetime import datetime, timezone
from email.utils import parsedate_to_datetime

_URL = re.compile(r"https?://[^\s<>\"']+", re.IGNORECASE)
_DANGEROUS = {".exe", ".scr", ".js", ".vbs", ".bat", ".cmd", ".lnk", ".iso", ".img", ".html", ".htm", ".svg", ".msi", ".jar", ".apk", ".dmg"}
_BRANDS = ("paypal", "apple", "google", "microsoft", "amazon", "netflix", "whatsapp")


def header(payload: dict, name: str) -> str:
    for item in payload.get("headers") or []:
        if str(item.get("name") or "").lower() == name.lower():
            return str(item.get("value") or "")[:300]
    return ""


def parse_message(message: dict) -> dict:
    payload = message.get("payload") or {}
    sender = header(payload, "From")
    subject = header(payload, "Subject")
    recipient = header(payload, "To")
    received = _date(header(payload, "Date"), message.get("internalDate"))
    text, attachments = _walk(payload)
    urls = []
    for match in _URL.findall(text):
        cleaned = re.sub(r"[),.;]+$", "", match)
        if cleaned.startswith("http") and cleaned not in urls:
            urls.append(cleaned[:500])
        if len(urls) >= 10:
            break
    return {
        "id": str(message.get("id") or ""),
        "sender": sender,
        "recipient": recipient,
        "subject": subject,
        "received_at": received,
        "text": text[:20000],
        "urls": urls,
        "attachments": attachments[:10],
        "spoof": _spoof(sender),
    }


def _walk(part: dict) -> tuple[str, list[dict]]:
    text = ""
    attachments = []
    filename = str(part.get("filename") or "")
    mime = str(part.get("mimeType") or "")
    body = part.get("body") or {}
    if filename:
        lowered = filename.lower()
        attachments.append({
            "filename": filename[:180],
            "mime_type": mime[:80],
            "size": int(body.get("size") or 0),
            "dangerous": any(lowered.endswith(ext) for ext in _DANGEROUS),
        })
    elif mime == "text/plain":
        text = _decode(body.get("data") or "")
    elif mime == "text/html" and not text:
        text = _plain_html(_decode(body.get("data") or ""))
    for child in part.get("parts") or []:
        child_text, child_files = _walk(child)
        if child_text and not text:
            text = child_text
        elif child_text and mime != "text/html":
            text = text or child_text
        attachments.extend(child_files)
    return text, attachments


def _decode(value: str) -> str:
    if not value:
        return ""
    try:
        padded = value + "=" * (-len(value) % 4)
        return base64.urlsafe_b64decode(padded.encode()).decode("utf-8", "replace")
    except Exception:
        return ""


def _plain_html(value: str) -> str:
    without = re.sub(r"(?is)<(script|style).*?>.*?</\1>", " ", value)
    without = re.sub(r"(?i)<br\s*/?>", "\n", without)
    without = re.sub(r"<[^>]+>", " ", without)
    return re.sub(r"\s+", " ", without).strip()


def _date(value: str, internal) -> datetime | None:
    if value:
        try:
            parsed = parsedate_to_datetime(value)
            if parsed.tzinfo is None:
                parsed = parsed.replace(tzinfo=timezone.utc)
            return parsed
        except (TypeError, ValueError):
            pass
    try:
        millis = int(internal)
    except (TypeError, ValueError):
        return None
    return datetime.fromtimestamp(millis / 1000, tz=timezone.utc)


def _spoof(sender: str) -> bool:
    match = re.search(r"^(.*)<([^>]+)>$", sender.strip())
    if match is None:
        return False
    display = match.group(1).lower()
    address = match.group(2).lower()
    domain = address.split("@")[-1]
    return any(brand in display and brand not in domain for brand in _BRANDS)
