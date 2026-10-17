# Deploy self-host — coparenting-api.caalisolutions.com

Reemplaza el flujo viejo de Hostinger VPS (borrado, ya no existe). Corre en Docker self-host, mismo patron que `kutta-app` / `caalisolutions-web` en `D:\srv\proxy`.

## DNS

`coparenting-api.caalisolutions.com` → A record `187.137.175.12` (IP de esta maquina, ya configurado via Hostinger DNS API).

## Deploy manual (sin CI runner, igual que los demas self-host)

```bash
cd D:/03_Proyectos/co-paternidad/deploy/selfhost
cp .env.example .env
cp .env.api.example .env.api
# .env: configura POSTGRES_PASSWORD
# .env.api: configura JWT_SECRET, REVENUECAT_WEBHOOK_AUTH_HEADER, ALIBABA_CLOUD_API_KEY (API key de Groq),
# ALIBABA_BASE_URL (https://api.groq.com/openai/v1) y ALIBABA_MODEL (qwen/qwen3.8-27b).
# Mantén AI_FEATURE_ENABLED=false hasta que decidas habilitar la función de IA.

docker compose build
docker compose up -d
docker compose exec api node dist/migrate.js
```

Confirma que la red compartida existe antes del primer deploy: `docker network inspect caddy_proxy` (si no existe: `docker network create caddy_proxy`).

## Config compartida

Bloque agregado en `D:\srv\proxy\caddy\Caddyfile`:

```caddyfile
coparenting-api.caalisolutions.com {
	encode zstd gzip
	reverse_proxy coparenting-api:8080
}
```

Tras cambiar el Caddyfile: `docker compose -f D:/srv/proxy/compose.yaml restart caddy` (o `docker exec caddy caddy reload --config /etc/caddy/Caddyfile`).

## Datos persistentes

- Postgres: `D:/srv/data/coparenting-api/postgres`
- Uploads: `D:/srv/data/coparenting-api/uploads`

## Actualizar despues de un cambio de codigo

```bash
cd D:/03_Proyectos/co-paternidad/deploy/selfhost
docker compose build api
docker compose up -d api
docker compose exec api node dist/migrate.js   # si hay migraciones nuevas
```
