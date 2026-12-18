# Master close-out checklist

Phases 5–18 plus post-18 leftovers are complete in code. Local runtime is **Python 3.12** with FastAPI **0.167** / Starlette **1.10**.

| Point | Code status | Ops remaining |
|---|---|---|
| Transparent results / logging / deploy templates | Done (`deploy/README.md`) | Deploy Nginx/UFW/systemd on VPS |
| Dependency pins + Dependabot + UPDATE.md | Done on **Py 3.12** | On Linux/arm64: `cryptography==51.0.1` then re-audit |
| Tips/News API + admin Flutter CRUD | Done + controller tests | — |
| Final security review docs/tests | Done — **209** pytest | — |
| FastAPI lifespan (no `on_event`) | Done | — |
| Retention apply path + CLI + systemd | Done | Staging `--apply` then decide prod kill switch |
| Gmail revoke reclaim + loop + timer | Done | Staging real revoke, then enable timer |
| Retention kill switch | Defaults **ON** (`RETENTION_KILL_SWITCH=true`) | Live DELETE only with `false` + `--apply` after staging |
| Live Google revoke | Worker ready; tests mock HTTP | Manual staging checklist |
| README accuracy (features + Alembic) | Done | — |

Print remaining ops steps anytime:

```bash
cd backend && bash scripts/ops_finish_checklist.sh
```

## Verify locally

```bash
cd backend
source .venv/bin/activate   # Python 3.12
./scripts/security_checks.sh   # Ruff pass; Bandit High/Medium = 0
pytest -q                      # 209 passed
./scripts/dependency_audit.sh  # cryptography-only findings on Intel macOS
```
