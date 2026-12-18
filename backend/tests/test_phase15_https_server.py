"""Phase 15: deploy templates keep API/Ollama off the public internet."""

from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEPLOY = ROOT / "deploy"
DOCS = ROOT / "backend" / "docs"


def test_nginx_template_terminates_tls_and_proxies_localhost():
    text = (DEPLOY / "nginx" / "cybersense.conf").read_text(encoding="utf-8")
    assert "listen 443 ssl" in text
    assert "127.0.0.1:8000" in text
    assert "Strict-Transport-Security" in text
    assert "acme-challenge" in text
    assert "return 301 https://" in text
    assert "0.0.0.0" not in text


def test_systemd_binds_localhost_with_proxy_headers():
    text = (DEPLOY / "systemd" / "cybersense-api.service").read_text(encoding="utf-8")
    assert "--host 127.0.0.1" in text
    assert "--proxy-headers" in text
    assert "--forwarded-allow-ips=127.0.0.1" in text
    # Bind flag must be loopback (comment may warn against 0.0.0.0).
    assert "--host 0.0.0.0" not in text


def test_worker_units_set_pythonpath():
    for name in ("cybersense-retention.service", "cybersense-gmail-revoke.service"):
        text = (DEPLOY / "systemd" / name).read_text(encoding="utf-8")
        assert "PYTHONPATH=." in text, f"{name} must set PYTHONPATH for app imports"
        assert "EnvironmentFile=" in text


def test_production_env_example_is_not_gitignored():
    gitignore = (ROOT / ".gitignore").read_text(encoding="utf-8")
    assert "!backend/.env.production.example" in gitignore
    assert (ROOT / "backend" / ".env.production.example").is_file()


def test_ufw_allows_only_ssh_http_https():
    text = (DEPLOY / "ufw" / "README.md").read_text(encoding="utf-8")
    assert "allow OpenSSH" in text
    assert "allow 80/tcp" in text
    assert "allow 443/tcp" in text
    assert "11434" in text  # documented as do-not-allow
    assert "8000" in text


def test_production_env_example_is_https_and_debug_false():
    text = (ROOT / "backend" / ".env.production.example").read_text(encoding="utf-8")
    assert "DEBUG=false" in text
    assert "EXPOSE_DEV_OTP=false" in text
    assert "GOOGLE_REDIRECT_URI=https://" in text
    assert "QWEN_BASE_URL=http://127.0.0.1:11434" in text
    assert "CORS_ORIGINS=*" not in text
    assert "APP_DATABASE_URL=" in text
    assert "RETENTION_KILL_SWITCH=true" in text
    assert "GMAIL_REVOKE_LOCK_LEASE_MINUTES=" in text
    assert "VIRUSTOTAL_API_URL=" in text
    assert "NVD_API_URL=" in text
    assert "WHATSAPP_TOKEN=" in text


def test_phase15_doc_exists():
    path = DOCS / "phase15_https_server_security.md"
    assert path.is_file()
    body = path.read_text(encoding="utf-8")
    assert "Let's Encrypt" in body or "Lets Encrypt" in body or "Certbot" in body
    assert "HTTPS" in body
    assert "Ollama" in body
