# Cyber Sense

## التشغيل

```bash
flutter pub get
flutter run
```

التطبيق يفتح في وضع المعاينة. الحسابات تبقى على الجهاز، ورمز التحقق يظهر على شاشة OTP.

| الدور | البريد | كلمة المرور | واتساب |
| --- | --- | --- | --- |
| مسؤول | admin@cybersense.app | Admin#2026 | +96890000001 |
| مستخدم | user@cybersense.app | User#2026 | +96879257752 |

اللغة والمظهر يُحفظان من الإعدادات، والعربية تقلب الواجهة من اليمين إلى اليسار.

لتشغيل الواجهة الخلفية:

```bash
cd backend
# يُفضّل Python 3.12: uv venv .venv --python 3.12
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
docker compose up -d
cp .env.example .env
# عبّئ APP_DATABASE_URL (مطلوب لتشغيل الـ API) ثم:
alembic upgrade head
uvicorn app.main:app --reload --app-dir .
```

ثم:

```bash
flutter run --dart-define=USE_MOCK=false
```

العنوان الافتراضي هو `https://backend.cybersense.tech/api/v1`. لخادم محلي استخدم `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`، وعلى محاكي أندرويد `http://10.0.2.2:8000/api/v1`. التوثيق التفاعلي المحلي على `http://127.0.0.1:8000/docs`.

للإنتاج (HTTPS خلف Nginx + Let's Encrypt + UFW): راجع `backend/docs/phase15_https_server_security.md` وفهرس القوالب في `deploy/README.md`. بناء الإصدار:

```bash
flutter build apk --dart-define=USE_MOCK=false \
  --dart-define=API_BASE_URL=https://backend.cybersense.tech/api/v1
```

إرسال واتساب يعمل عبر مزود تجريبي أثناء التطوير. لإرساله عبر GOWA اضبط `OTP_PROVIDER=gowa` وعنوان البوابة وبيانات الدخول في `backend/.env`. لـ Meta Cloud API استخدم `OTP_PROVIDER=whatsapp`. لا تُحفظ كلمات المرور ولا رموز التحقق بنصها الأصلي.

## English

Cyber Sense is a cybersecurity app: Flutter client, FastAPI API, PostgreSQL. It covers accounts, WhatsApp OTP, JWT sessions, user/admin RBAC, URL/email scanning with threat intel, Gmail read-only OAuth (AES-GCM tokens), local AI assist, news/tips, account erasure, and retention tooling.

New passwords are Argon2id hashes and must be 9–16 characters with upper and lower case, a number, and an allowed symbol. Signing in still accepts the password already stored for an account. Verification codes are stored as hashes. The password rules are in `backend/docs/password_policy.md`.

## Mobile app

```bash
flutter pub get
flutter run
```

The app starts in preview mode. Accounts stay on the device, and the development OTP is shown on the verification screen.

| Role | Email | Password | WhatsApp |
| --- | --- | --- | --- |
| Admin | admin@cybersense.app | Admin#2026 | +96890000001 |
| User | user@cybersense.app | User#2026 | +96879257752 |

Language and appearance are saved from Settings. Arabic switches the layout to right-to-left.

To use the API instead of preview data:

```bash
flutter run --dart-define=USE_MOCK=false
```

The default API is `https://backend.cybersense.tech/api/v1`. For a local API pass `--dart-define=API_BASE_URL=http://127.0.0.1:8000/api/v1`. An Android emulator reaches the computer at `http://10.0.2.2:8000/api/v1`.

Production HTTPS (Nginx, Let's Encrypt, UFW, localhost-bound API/Ollama) is documented in `backend/docs/phase15_https_server_security.md` with templates indexed in `deploy/README.md`. Release builds must pass an `https://` `API_BASE_URL` for non-local hosts.

## API

Python **3.12** preferred (`backend/.python-version`). On this machine: `uv python install 3.12`.

```bash
cd backend
# uv venv .venv --python 3.12   # recommended
python3 -m venv .venv           # only if the interpreter is already 3.12+
source .venv/bin/activate
pip install -r requirements.txt
docker compose up -d
cp .env.example .env
# Set APP_DATABASE_URL (required for the API process), then:
# Schema: alembic upgrade head  (owner DATABASE_URL)
uvicorn app.main:app --reload --app-dir .
```

Open `http://127.0.0.1:8000/docs` when `DEBUG=true`.

Schema changes go through Alembic only. The API process must use `APP_DATABASE_URL` and keep `AUTO_CREATE_TABLES=false` — startup refuses DDL outside controlled test paths. From `backend`, run `alembic upgrade head` with the owner `DATABASE_URL`, then start uvicorn. Seed/demo accounts come from the account seed path after a valid schema, not from `create_all`.

Set `OTP_PROVIDER=gowa` after the GOWA base URL, username, and password are filled, or `OTP_PROVIDER=whatsapp` for the Meta Cloud API. Until then the provider is `mock`, and `EXPOSE_DEV_OTP=true` returns the code in the API response for local testing. Do not enable that outside development. The OTP screen sends and resends through this provider when the app is started with `USE_MOCK=false`.

News and vulnerability intelligence is documented in `backend/docs/news_intelligence.md`. Keys stay in `backend/.env`. An empty `GNEWS_API_KEY` skips GNews and leaves the other sources running.

Dependency pins, `pip-audit`, Dependabot, and update/rollback steps: `UPDATE.md` and `backend/docs/phase16_dependency_security.md`.

## Access

Signing in checks the stored password, sends a one-time code, then returns a short-lived access token and a rotating refresh token. A new password, including registration, reset, and change password, must pass the rules in `backend/docs/password_policy.md`. Admins can search accounts, change roles, and activate, deactivate, ban, or delete them. A person cannot change their own access. Sessions can be ended one by one or all at once.
