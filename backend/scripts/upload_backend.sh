#!/bin/bash
# Upload the current backend code to the VPS and apply pending migrations
# before the API restarts. Does not send .env or the virtualenv.
set -euo pipefail

cd "$(dirname "$0")/.."

COPYFILE_DISABLE=1 tar --format=ustar \
  --exclude='.env' \
  --exclude='.venv' \
  --exclude='__pycache__' \
  --exclude='*.pyc' \
  --exclude='.pytest_cache' \
  -cf - app alembic alembic.ini requirements.txt \
| ssh -o PreferredAuthentications=password -o PubkeyAuthentication=no root@77.216.130.51 "set -e
find /opt/cybersense/backend -name '._*' -delete
tar -xf - -C /opt/cybersense/backend
find /opt/cybersense/backend -name '._*' -delete
cd /opt/cybersense/backend
.venv/bin/python -c 'from sqlalchemy import create_engine, text; from app.core.config import settings
try:
    engine = create_engine(settings.database_url)
    with engine.begin() as conn:
        conn.execute(text(\"GRANT SELECT, INSERT, UPDATE, DELETE ON TABLE password_login_failures TO cybersense_app\"))
    print(\"GRANT_OK\")
except Exception as exc:
    print(\"GRANT_FAILED\", type(exc).__name__)
'
.venv/bin/alembic upgrade head
.venv/bin/alembic current
systemctl restart cybersense-api
systemctl is-active cybersense-api
curl -fsS -m 8 http://127.0.0.1:8000/api/v1/health; echo
curl -sS -m 8 -X POST http://127.0.0.1:8000/api/v1/auth/biometric/enable -H 'Content-Type: application/json' -d '{}' -w '\nbiometric_enable=%{http_code}\n'
"
