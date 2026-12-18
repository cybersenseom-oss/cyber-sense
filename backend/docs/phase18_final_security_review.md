# Phase 18 — Testing and final security review

## Required coverage matrix

| Topic | Tests |
|---|---|
| Authentication | `test_password_policy.py`, `test_security.py`, `test_otp_security.py`, `test_guest_privacy.py`, `test_phase8_auth_otp.py` |
| OTP generation / expiry / resend / lockout | `test_otp_security.py`, `test_phase8_auth_otp.py` |
| JWT validation | `test_phase18_jwt_session.py` |
| Session expiry (idle + absolute) | `test_phase9_rbac.py`, `test_phase18_jwt_session.py` |
| RBAC / admin authorization | `test_phase9_rbac.py`, `test_phase4_*`, `test_phase17_news_tips.py` |
| Gmail OAuth + AES-GCM tokens | `test_gmail_oauth.py`, `test_phase10_gmail.py`, `test_phase5_secrets.py` |
| Input validation + SSRF | `test_phase7_validation.py`, `test_scanning.py`, `test_threat_intel.py` |
| Threat intel failures / AI timeouts | `test_phase12_threat_intel.py`, `test_phase11_local_ai.py`, `test_risk_calculator.py` |
| News / tips access | `test_phase17_news_tips.py`, `test_security_news_feed.py`, `test_news_intel.py` |
| Error handling / logging | `test_phase14_error_logging.py`, `test_phase6_secure_coding.py` |

External OTP, Gmail, VT, Safe Browsing, WHOIS, and Qwen are **mocked** in automated tests. No real WhatsApp OTP and no live Gmail accounts.

## Verification commands

```bash
cd backend
./scripts/security_checks.sh
./scripts/dependency_audit.sh   # Intel macOS may still flag cryptography 48.x; Linux/arm64 bump to 51.x
.venv/bin/pytest -q

cd ..
flutter test \
  test/tips_catalog_test.dart \
  test/admin_content_controller_test.dart \
  test/intel_query_test.dart \
  test/otp_screen_test.dart \
  test/token_store_test.dart \
  test/password_policy_test.dart \
  test/transparent_results_test.dart \
  test/app_config_https_test.dart \
  test/account_erasure_flow_test.dart
```

## security.mdc review (Phase 18 close)

Confirmed by implementation + tests:

- Argon2id hasher; AES-GCM Gmail tokens (not Fernet)
- OTP hashed with pepper; counters/lockout survive restart
- JWT + `user_sessions` row; logout/refresh check the row
- Roles `user`/`admin` via FastAPI dependencies
- Secrets via Settings / `.env`; Flutter has no API keys
- SQLAlchemy/Pydantic only; SSRF blocks for scan/intel fetches
- Soft-disable ≠ erase; erase via shared service + outbox
- Retention apply path exists; default kill switch remains ON
- Client errors generic; logs redact secrets

## Known intentional leftovers

| Item | Reason |
|---|---|
| cryptography ≥49 on Intel macOS | No x86_64 wheel — bump on Linux/arm64 deploy |
| Production `RETENTION_KILL_SWITCH=false` | Ops flip after staging apply + backup |
| Live Google revoke against prod tokens | Manual staging checklist in `gmail_revoke_outbox.md` |

## Closing status (recorded)

| Check | Result |
|---|---|
| `./scripts/security_checks.sh` (Ruff + Bandit) | Pass — Bandit High/Medium = 0 (Low only) |
| `pytest -q` | Pass — **209** passed |
| Flutter security-related suite | Pass |
| `./scripts/dependency_audit.sh` | FastAPI/Starlette/transitive cleared on Py 3.12; cryptography 48→51 remains Intel-mac wheel gap |
| security.mdc review | Pass against live controls listed above |

Phase 18 closes the Master Secure Development sequence (phases 5–18 gap-close + final review).
