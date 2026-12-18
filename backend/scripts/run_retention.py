"""Retention dry-run / apply CLI.

Default is dry-run. Apply requires RETENTION_KILL_SWITCH=false in the
environment and an explicit --apply flag. Never prints PII.

Usage (from backend/):
  PYTHONPATH=. .venv/bin/python scripts/run_retention.py
  PYTHONPATH=. .venv/bin/python scripts/run_retention.py --apply
"""

from __future__ import annotations

import argparse
import json

from app.core.database import SessionLocal
from app.services.retention import apply_deletes, preview, with_advisory_lock


def _serialize(report) -> dict:
    return {
        "dry_run": report.dry_run,
        "kill_switch": report.kill_switch,
        "applied": report.applied,
        "notes": list(report.notes),
        "candidates": [
            {
                "table": c.table,
                "reason": c.reason,
                "count": c.count,
                "excluded": c.excluded,
                "exclusion_reason": c.exclusion_reason,
                "deleted": c.deleted,
                "apply": c.apply,
            }
            for c in report.candidates
        ],
    }


def main() -> None:
    parser = argparse.ArgumentParser(description="Cyber Sense retention job")
    parser.add_argument(
        "--apply",
        action="store_true",
        help="Attempt live DELETE (refused unless RETENTION_KILL_SWITCH=false)",
    )
    args = parser.parse_args()

    db = SessionLocal()
    try:
        if args.apply:
            report = with_advisory_lock(db, apply_deletes)
        else:
            report = with_advisory_lock(db, lambda s: preview(s, dry_run=True))
        print(json.dumps({"ok": True, "report": _serialize(report)}))
    finally:
        db.close()


if __name__ == "__main__":
    main()
