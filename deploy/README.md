# Deploy templates

Copy these onto the VPS; do not commit live secrets. Full HTTPS checklist: `backend/docs/phase15_https_server_security.md`.

## Layout

| Path | Role |
|---|---|
| `nginx/cybersense.conf` | ACME + HTTPS reverse proxy to `127.0.0.1:8000` |
| `nginx/cp.cybersense.tech.conf` | HTTPS static host for the admin control panel |
| `admin-control-panel.md` | DNS, CORS, build, and cutover for `cp.cybersense.tech` |
| `ufw/README.md` | Allow SSH / 80 / 443 only |
| `systemd/cybersense-api.service` | uvicorn on localhost |
| `systemd/cybersense-gmail-revoke.service` | Oneshot Gmail revoke outbox worker |
| `systemd/cybersense-gmail-revoke.timer` | Every 5 minutes |
| `systemd/cybersense-retention.service` | Retention job (dry-run by default) |
| `systemd/cybersense-retention.timer` | Daily |

## Safe defaults

- API binds `127.0.0.1` only — Nginx terminates TLS.
- Worker units set `PYTHONPATH=.` so `import app` works.
- Retention unit runs `scripts/run_retention.py` **without** `--apply`. Live DELETE needs `RETENTION_KILL_SWITCH=false` and an ExecStart change to `--apply` after staging approval (`backend/docs/retention_policy.md`).
- Gmail revoke timer: enable after staging revoke succeeds (`backend/docs/gmail_revoke_outbox.md`).

## Install sketch

```bash
sudo cp deploy/systemd/cybersense-*.service deploy/systemd/cybersense-*.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now cybersense-api.service
# After staging checks:
# sudo systemctl enable --now cybersense-gmail-revoke.timer
# sudo systemctl enable --now cybersense-retention.timer
```
