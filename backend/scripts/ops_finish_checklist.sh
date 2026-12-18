#!/usr/bin/env bash
# Remaining operator steps after in-repo Master close-out.
# Does NOT flip RETENTION_KILL_SWITCH, call Google, or deploy a VPS.
set -euo pipefail
cd "$(dirname "$0")/.."

echo "=== Cyber Sense ops finish checklist ==="
echo
echo "1) Runtime"
echo "   - Local/dev: Python 3.12 venv (see docs/python_runtime_upgrade.md)"
echo "   - Linux/Apple Silicon prod: bump cryptography to 51.0.1 and re-run ./scripts/dependency_audit.sh"
echo
echo "2) VPS deploy"
echo "   - Follow deploy/README.md + docs/phase15_https_server_security.md"
echo "   - Never commit live backend/.env"
echo
echo "3) Gmail revoke (staging first)"
echo "   - Follow docs/gmail_revoke_outbox.md manual checklist"
echo "   - Then: systemctl enable --now cybersense-gmail-revoke.timer"
echo
echo "4) Retention apply (staging first)"
echo "   - Backup DB"
echo "   - Dry-run: PYTHONPATH=. .venv/bin/python scripts/run_retention.py"
echo "   - Only after review: set RETENTION_KILL_SWITCH=false and run with --apply"
echo "   - Keep production kill switch true until that staging apply succeeds"
echo
echo "This script prints guidance only. No secrets, no live deletes, no Google calls."
