# Admin control panel — production cutover

The panel is a static Vite app. It is **not** a second backend and it does **not** use a second users table.

| Public URL | Role |
|---|---|
| https://cp.cybersense.tech | Admin SPA (this app) |
| https://backend.cybersense.tech | Existing FastAPI |
| https://cybersense.tech | Existing public site (unchanged) |

Discovered VPS public IPv4 (from current operations): `77.216.130.51`. Do not expose FastAPI port 8000.

## 1. Backend (already in this repo)

Restart/reload the API **after** deploying this code so the new admin endpoints exist:

- `GET /api/v1/admin/session`
- `GET /api/v1/users` (pagination + verification filter)
- `GET /api/v1/users/{id}`
- `POST /api/v1/users`
- `PATCH /api/v1/users/{id}` (identity fields)
- `POST /api/v1/users/{id}/reset-password`
- `GET /api/v1/users/stats` (verified / unverified / new_7d)
- `GET /api/v1/audit-logs` (search + pagination)

No Alembic migration is required for this panel.

On the VPS `.env` (do **not** overwrite blindly), set an explicit allow-list:

```
CORS_ORIGINS=https://cp.cybersense.tech,https://cybersense.tech
```

Then reload `cybersense-api`. Do not use `*`.

## 2. Build and install the SPA

```bash
cd admin-web
npm ci
VITE_API_BASE_URL=https://backend.cybersense.tech/api/v1 npm run build
sudo mkdir -p /opt/cybersense/admin-web
sudo rsync -a --delete dist/ /opt/cybersense/admin-web/dist/
```

## 3. Nginx + TLS

Do **not** enable `cp.cybersense.tech.conf` (HTTPS) until `/etc/letsencrypt/live/cp.cybersense.tech` exists — `nginx -t` will fail on missing cert files.

```bash
sudo mkdir -p /var/www/certbot
sudo cp deploy/nginx/cp.cybersense.tech.http-bootstrap.conf /etc/nginx/sites-available/cp.cybersense.tech.conf
sudo ln -sf /etc/nginx/sites-available/cp.cybersense.tech.conf /etc/nginx/sites-enabled/
sudo nginx -t && sudo systemctl reload nginx
# After the Cloudflare A record for cp exists and HTTP-01 can reach this host:
sudo certbot --nginx -d cp.cybersense.tech
sudo cp deploy/nginx/cp.cybersense.tech.conf /etc/nginx/sites-available/cp.cybersense.tech.conf
sudo nginx -t && sudo systemctl reload nginx
```

Do not replace `deploy/nginx/cybersense.conf` (API vhost).

## 4. Cloudflare DNS (manual)

If Cloudflare is the DNS for `cybersense.tech`, add **only**:

| Type | Name | IPv4 | Proxy |
|---|---|---|---|
| A | `cp` | `77.216.130.51` | Proxied (orange cloud), if Universal SSL is active |

Do **not** change records for `cybersense.tech` or `backend.cybersense.tech`.

This step requires Cloudflare dashboard access. It is not applied from this repository.

## 5. First administrator

There is no public admin registration. Promote an existing user with `PATCH /api/v1/users/{id}` `{ "role": "admin" }` from an already-admin session, or use the seeded/ops admin account already in the database.
