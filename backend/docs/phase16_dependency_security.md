# Phase 16 — Dependency security

## Pins

- Backend: exact `==` pins in `requirements.txt` and `requirements-dev.txt`.
- Flutter: compatible ranges in `pubspec.yaml`; resolutions locked in committed `pubspec.lock`.
- Do not auto-install incompatible major versions (Dependabot ignores `semver-major`).
- Runtime target: **Python 3.12** (`backend/.python-version`). Recreate `.venv` with that interpreter.

## Auditing

| Tool | Where |
|---|---|
| `pip-audit` | `backend/scripts/dependency_audit.sh` |
| Ruff + Bandit | `backend/scripts/security_checks.sh` |
| `flutter pub outdated` | Manual / CI note in `UPDATE.md` |
| Dependabot | `.github/dependabot.yml` (pip, pub, github-actions) |

Install audit tooling:

```bash
cd backend
# Prefer: uv venv .venv --python 3.12 && source .venv/bin/activate
pip install -r requirements-dev.txt
./scripts/dependency_audit.sh
```

## Process docs

`UPDATE.md` (repo root) covers dependency updates, security patching, backup, migration, and rollback.

## Security bumps applied

| Package | To | Notes |
|---|---|---|
| Runtime | **Python 3.12.16** | Via `uv python install 3.12` |
| `fastapi` | **0.167.0** | Unlocks Starlette 1.x |
| `starlette` | **1.10.0** | Clears Starlette 0.x advisories |
| `uvicorn` | **0.40.0** | Compatible with FastAPI 0.167 |
| `cryptography` | **48.0.1** | AES-GCM unchanged (not Fernet). Newest **binary** wheel with macOS Intel universal2; ≥49 is arm64-mac/Linux/Windows only |
| `PyJWT` | **2.15.1** | Same major |
| Transitive | anyio 4.16 / dnspython 2.9.2 / python-dotenv 1.2.4 | Cleared by Python 3.12 |

Full suite: **209 passed**. Bandit High/Medium = 0.

## Remaining pip-audit (cryptography only)

On this Intel macOS host, `pip-audit` still reports 3 cryptography advisories fixed in ≥49/≥50. Those wheels are **not published for macOS x86_64**.

| Deploy target | Action |
|---|---|
| Linux / Apple Silicon | Bump to `cryptography==51.0.1` (or current), re-run audit until clean |
| Intel macOS (local) | Keep `48.0.1` binary; do not compile from source without OpenSSL toolchain |

See `python_runtime_upgrade.md`.

## Tests

```bash
cd backend && pytest tests/test_phase16_dependency_security.py -q
./scripts/dependency_audit.sh
```
