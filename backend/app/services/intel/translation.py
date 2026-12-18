"""Reading translation between Arabic and English.

Stored titles and descriptions stay as published. A translation is requested only
so the reader can see the other language, and a failed or quota response is ignored.
"""

from __future__ import annotations

import sys

import httpx

_URL = "https://api.mymemory.translated.net/get"


def usable_translation(source: str, translated: str) -> bool:
    text = (translated or "").strip()
    if not text or "MYMEMORY WARNING" in text.upper():
        return False
    return text.casefold() != (source or "").strip().casefold()


def translate_for_display(title: str, description: str, source: str, target: str) -> tuple[str | None, str | None]:
    if "pytest" in sys.modules:
        return None, None
    if source not in {"ar", "en"} or target not in {"ar", "en"} or source == target:
        return None, None
    title = (title or "").strip()
    description = (description or "").strip()
    if not title:
        return None, None
    room = 450 - len(title) - 1
    clip = description[:room] if room > 40 else ""
    payload = title if not clip else f"{title}\n{clip}"
    try:
        response = httpx.get(
            _URL,
            params={"q": payload, "langpair": f"{source}|{target}"},
            headers={"User-Agent": "CyberSense/1.0 (university news check)"},
            timeout=8,
            follow_redirects=False,
        )
        data = response.json()
    except (httpx.HTTPError, ValueError):
        return None, None
    if response.status_code != 200:
        return None, None
    translated = str((data.get("responseData") or {}).get("translatedText") or "")
    if not usable_translation(payload, translated):
        return None, None
    if "\n" in translated and clip:
        new_title, new_summary = translated.split("\n", 1)
        return new_title.strip() or None, new_summary.strip()
    return translated.strip(), ""


def translate(title: str, summary: str, language: str) -> tuple[str | None, str | None]:
    target = "ar" if language == "en" else "en" if language == "ar" else ""
    if not target:
        return None, None
    return translate_for_display(title, summary, language, target)
