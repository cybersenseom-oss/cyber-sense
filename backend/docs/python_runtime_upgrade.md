# Python runtime upgrade

## Current local target

- **Python 3.12** (`.python-version`)
- Recreate venv:

```bash
# Install interpreter once (uv)
curl -LsSf https://astral.sh/uv/install.sh | sh
export PATH="$HOME/.local/bin:$PATH"
uv python install 3.12

cd backend
rm -rf .venv
uv venv .venv --python 3.12
source .venv/bin/activate
uv pip install -r requirements.txt -r requirements-dev.txt
pytest -q
./scripts/security_checks.sh
./scripts/dependency_audit.sh
```

## Cleared by 3.12 + current pins

FastAPI 0.167 / Starlette 1.10 / anyio / dnspython / python-dotenv advisories that blocked Python 3.9.

## Still blocked on Intel macOS

`cryptography` ≥49 has **no macOS x86_64 wheel**. Production Linux or Apple Silicon should pin `cryptography==51.0.1` (AES-GCM only; never Fernet) and re-audit.

Do not compile cryptography from source on production without a reviewed OpenSSL/build pipeline.
