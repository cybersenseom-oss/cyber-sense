"""Intel scheduler can be stopped from lifespan without hanging."""

from __future__ import annotations

import time

from app.services.intel import scheduler as sched


def test_stop_scheduler_exits_loop(monkeypatch):
    monkeypatch.setattr(sched, "INTERVALS", {"rss": 3600})
    monkeypatch.setattr(sched, "run_job", lambda name: "ok")
    # Reset module state for isolation
    with sched._lock:
        sched._started = False
        sched._thread = None
    sched._stop.clear()

    sched.start_scheduler()
    assert sched._started is True
    time.sleep(0.05)
    sched.stop_scheduler(timeout=1.0)
    assert sched._started is False
    assert sched._thread is None
