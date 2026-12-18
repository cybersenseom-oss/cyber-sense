# Cyber Sense control panel

Separate web admin for `https://cp.cybersense.tech`. It talks only to the existing FastAPI API at `https://backend.cybersense.tech/api/v1`. It does not have its own user database.

## Local development

```bash
cd admin-web
npm install
# Vite proxies /api to http://127.0.0.1:8000
npm run dev
```

Open `http://127.0.0.1:4173`. Sign in with an **admin** account. Ordinary users receive 403 after OTP.

Production API URL is baked in at build time:

```
VITE_API_BASE_URL=https://backend.cybersense.tech/api/v1
```

Never put JWT secrets, OTP peppers, or database passwords in this frontend.

## Production build

```bash
cd admin-web
npm ci
npm run build
```

Copy `dist/` to `/opt/cybersense/admin-web/dist` on the VPS. Nginx template: `deploy/nginx/cp.cybersense.tech.conf`.
