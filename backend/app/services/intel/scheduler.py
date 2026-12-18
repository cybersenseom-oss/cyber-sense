from __future__ import annotations

import logging
import threading
import time

from app.core.database import SessionLocal
from app.services.intel.sync import JOBS

logger = logging.getLogger(__name__)

INTERVALS = {
    "rss": 15 * 60,
    "gnews": 60 * 60,
    "hackernews": 30 * 60,
    "nvd": 60 * 60,
    "kev": 6 * 60 * 60,
    "epss": 24 * 60 * 60,
}

_lock = threading.Lock()
_running: set[str] = set()
_started = False
_stop = threading.Event()
_thread: threading.Thread | None = None


def run_job(name: str) -> str:
    job = JOBS.get(name)
    if job is None:
        return "unknown"
    with _lock:
        if name in _running:
            return "already_running"
        _running.add(name)
    try:
        db = SessionLocal()
        try:
            return job(db)
        finally:
            db.close()
    except Exception:
        logger.exception("intel job failed source=%s", name)
        return "error"
    finally:
        with _lock:
            _running.discard(name)


def start_scheduler() -> None:
    global _started, _thread
    with _lock:
        if _started:
            return
        _started = True
        _stop.clear()
        _thread = threading.Thread(target=_loop, name="cyber-sense-intel", daemon=True)
        _thread.start()


def stop_scheduler(*, timeout: float = 2.0) -> None:
    """Signal the intel loop to exit (used from FastAPI lifespan shutdown)."""
    global _started, _thread
    _stop.set()
    thread = _thread
    if thread is not None and thread.is_alive():
        thread.join(timeout=timeout)
    with _lock:
        _started = False
        _thread = None


def _loop() -> None:
    due = {name: 0.0 for name in INTERVALS}
    while not _stop.is_set():
        now = time.monotonic()
        for name, interval in INTERVALS.items():
            if _stop.is_set():
                break
            if now >= due[name]:
                due[name] = now + interval
                run_job(name)
        _stop.wait(20)
