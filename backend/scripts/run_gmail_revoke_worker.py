"""Process pending Gmail revoke outbox rows (ops / staging).

Does not print tokens. Google HTTP is real when credentials and tokens exist —
use staging OAuth clients only unless production revoke is explicitly approved.

Usage (from backend/):
  PYTHONPATH=. .venv/bin/python scripts/run_gmail_revoke_worker.py --limit 20
  PYTHONPATH=. .venv/bin/python scripts/run_gmail_revoke_worker.py --loop --interval 30
"""

from __future__ import annotations

import argparse
import json
import time

from app.services.gmail.revoke_outbox import run_worker_once


def main() -> None:
    parser = argparse.ArgumentParser(description="Process Gmail revoke outbox")
    parser.add_argument("--limit", type=int, default=20)
    parser.add_argument("--loop", action="store_true", help="Repeat batches until interrupted")
    parser.add_argument("--interval", type=float, default=30.0, help="Seconds between loop batches")
    args = parser.parse_args()

    while True:
        result = run_worker_once(limit=args.limit)
        print(json.dumps({"ok": True, "results": result}))
        if not args.loop:
            break
        time.sleep(max(1.0, float(args.interval)))


if __name__ == "__main__":
    main()
