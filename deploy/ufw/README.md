# UFW — Cyber Sense production firewall (Phase 15)

Expose only SSH, HTTP (ACME + redirect), and HTTPS. Keep FastAPI (`8000`), Ollama (`11434`), and PostgreSQL (`5432`) off the public internet.

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH
sudo ufw allow 80/tcp
sudo ufw allow 443/tcp
sudo ufw enable
sudo ufw status verbose
```

Do **not**:

```bash
# Wrong — public API / model / database
sudo ufw allow 8000/tcp
sudo ufw allow 11434/tcp
sudo ufw allow 5432/tcp
```

Ollama must listen on `127.0.0.1` only (for example `OLLAMA_HOST=127.0.0.1`). FastAPI binds via systemd to `127.0.0.1:8000`.
