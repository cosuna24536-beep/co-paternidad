# Hostinger VPS backend

CoParenting MX can avoid Firebase/Google Cloud for v1 by running the backend on
the Hostinger VPS.

## Target Architecture

- `coparenting-api.caalisolutions.com`: Fastify API.
- Postgres: primary relational database.
- Local VPS volume: private family uploads.
- Caddy: reverse proxy and HTTPS termination.
- RevenueCat: mobile in-app purchases and webhook events.
- Expo/EAS: iOS and Android builds.

## Deploy Steps

1. Point `coparenting-api.caalisolutions.com` DNS to the VPS IP.
2. Copy `deploy/hostinger/.env.example` to `deploy/hostinger/.env` on the VPS.
3. Generate strong values for `POSTGRES_PASSWORD`, `JWT_SECRET`, and
   `REVENUECAT_WEBHOOK_AUTH_HEADER`.
4. Copy the repo to `/opt/coparenting`.
5. Start Postgres/API:

```bash
cd /opt/coparenting/deploy/hostinger
docker compose up -d --build postgres api
docker compose exec api node dist/migrate.js
```

6. Add this block to `/etc/caddy/Caddyfile`:

```caddy
coparenting-api.caalisolutions.com {
  reverse_proxy 127.0.0.1:8080
}
```

7. Reload Caddy:

```bash
caddy validate --config /etc/caddy/Caddyfile
systemctl reload caddy
```

## RevenueCat Webhook

Configure RevenueCat webhook URL:

```text
https://coparenting-api.caalisolutions.com/webhooks/revenuecat
```

Set the `Authorization` header to exactly the same value as
`REVENUECAT_WEBHOOK_AUTH_HEADER`.

To read the header for copying into RevenueCat without committing it:

```bash
ssh root@177.7.41.181 "grep '^REVENUECAT_WEBHOOK_AUTH_HEADER=' /opt/coparenting/deploy/hostinger/.env"
```

## Mobile Environment

Add this public API URL to EAS/local mobile envs:

```env
EXPO_PUBLIC_API_BASE_URL=https://coparenting-api.caalisolutions.com
```
