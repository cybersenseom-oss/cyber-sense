# Dependency updates and security patching

Phase 16 process for Cyber Sense (Flutter + FastAPI). Do **not** auto-install incompatible major versions.

## Inventory

| Stack | Declared | Locked / pinned |
|---|---|---|
| Backend runtime | `backend/requirements.txt` (`pkg==version`) | Exact pins in that file |
| Backend tooling | `backend/requirements-dev.txt` | Exact pins (+ includes runtime) |
| Flutter | `pubspec.yaml` (compatible ranges) | `pubspec.lock` (committed) |

Secrets stay in `backend/.env` (never commit). Production env template: `backend/.env.production.example`.

## Routine updates (compatible / patch)

1. **Backup** the database and note the current Alembic revision (`alembic current`).
2. Create a branch from a clean tree.
3. Backend:
   ```bash
   cd backend
   source .venv/bin/activate
   pip install -U pip
   # Bump only the intended package pin in requirements*.txt
   pip install -r requirements-dev.txt
   ./scripts/dependency_audit.sh
   pytest -q
   ./scripts/security_checks.sh
   ```
4. Flutter:
   ```bash
   flutter pub get
   flutter pub outdated
   dart pub outdated
   # Prefer: flutter pub upgrade --major-versions is OFF by default
   flutter pub upgrade   # compatible only
   flutter test
   flutter analyze
   ```
5. Open a PR. Merge only after GitHub Actions `ci` (`.github/workflows/ci.yml`) / local suite green.
6. Deploy: see `backend/docs/phase15_https_server_security.md`.

Dependabot (`.github/dependabot.yml`) opens weekly PRs for pip/pub and ignores **semver-major** by default.

## Security patching

1. Triage advisories from `pip-audit`, GitHub Dependabot alerts, and pub.dev / NVD notes.
2. Prefer the smallest safe bump that fixes the CVE.
3. If a fix requires a **major** upgrade: treat as a project change — read changelogs, run full backend + Flutter suites, re-check `.cursor/rules/security.mdc` (Argon2id, AES-GCM, OTP, SSRF, etc.).
4. Document the advisory ID and chosen version in the PR description.
5. Do not leave known high/critical findings untracked.

## Backup requirements (before dependency or schema changes)

- Logical dump of PostgreSQL (owner role): `pg_dump` of the live DB.
- Record Alembic head revision and app git SHA.
- Keep a copy of the production `.env` offline (operator vault) — never in git.
- For Flutter store releases: keep the previous store build artifact until the new build is verified.

## Migration procedure (when a dep forces schema work)

1. Backup (above).
2. Apply Alembic with **owner** `DATABASE_URL` only: `alembic upgrade head`.
3. Grant new objects to `cybersense_app` if needed.
4. Restart API using `APP_DATABASE_URL` (never fall back to `DATABASE_URL`).
5. Confirm schema gate and `/api/v1` health.
6. Schema changes stay additive unless a separate approved rewrite plan exists.

## Rollback procedure

1. **App only:** redeploy the previous git SHA / container image; restore previous `requirements*.txt` / `pubspec.lock`.
2. **Failed migration:** `alembic downgrade <previous_revision>` only if the downgrade path is tested and the backup is intact; otherwise restore the DB dump.
3. **Flutter:** ship the previous store build; do not force users onto a broken API contract.
4. Re-run `./scripts/dependency_audit.sh` and smoke auth + scan after rollback.

## Commands reference

```bash
# Backend vulnerability scan + pin checks
cd backend && ./scripts/dependency_audit.sh

# Existing Phase 6 static checks
cd backend && ./scripts/security_checks.sh

# Flutter outdated report (manual review)
flutter pub outdated
```

## Policy

- Pin backend packages with `==`.
- Commit `pubspec.lock`.
- Do not merge Dependabot majors without human review.
- Do not invent credentials or commit `.env`.
- Retention apply and Gmail revoke workers are implemented; production kill-switch flip and live Google revoke stay ops-gated (`retention_policy.md`, `gmail_revoke_outbox.md`).
- Runtime target is **Python 3.12** (`backend/.python-version`) with `fastapi==0.167.0`, `starlette==1.10.0`, `cryptography==48.0.1` on Intel macOS. Linux/Apple Silicon should bump cryptography to `51.0.1` — see `backend/docs/python_runtime_upgrade.md`.
