# Verify recipe — apps/api (Fastify + Postgres)

## Gotcha: port 8080 taken

Host ya tiene container `filebrowser` publicado en 0.0.0.0:8080. NO usar 8080 pa dev server local — usa 8091 (u otro libre), revisa con `netstat -ano | grep LISTENING`.

## Setup rapido

```bash
# Postgres desechable (test creds, ephemeral)
docker run -d --name coparenting-audit-pg -e POSTGRES_DB=coparenting -e POSTGRES_USER=coparenting -e POSTGRES_PASSWORD=localtest123 -p 127.0.0.1:5432:5432 postgres:17-alpine
# espera pg_isready antes de seguir

cd apps/api
cp .env.example .env
# editar .env: DATABASE_URL=postgres://coparenting:localtest123@127.0.0.1:5432/coparenting
# editar .env: PORT=8091 (evitar 8080)
# JWT_SECRET cualquier string 32+ chars

npm install
npm run migrate   # aplica 001..009 (ver src/migrations/)
npm run dev        # tsx watch, loguea a stdout/log file, no bloquea
```

Cleanup al terminar: `taskkill //F //PID <pid>`, `docker rm -f coparenting-audit-pg`, `rm apps/api/.env` (gitignored, seguro borrar).

## Rutas reales (campos zod, no adivinar)

- `POST /auth/register` → body: `{email, password, displayName}` (NO `name`)
- `POST /auth/login` → `{email, password}`
- `POST /families` → `{familyName, displayName}` (NO `name`)
- `POST /families/:id/children` → `{displayName, birthDate}` (NO `name`)
- `POST /families/:id/invites` → sin body, requiere rol manager/payer
- `POST /families/join` → `{inviteCode, displayName}`
- `POST /families/:id/files` → multipart, campo `folder` (NO `category`) enum `receipts|diary|docs`, campo `file`. Content-type debe ser image/*, video/*, o application/pdf — texto plano rechazado.

## Bug arreglado (2026-08-20)

`GET /families/:familyId/children/:childId/medical` daba 500 siempre — SQL ambiguo en JOIN con `family_files`. Ya arreglado en `server.ts:608` (`mr.family_id = $1`). Verificado con flujo real (crear record → GET medical → 200).

## Discrepancia de dominio (no bug de codigo, revisar infra)

`deploy/hostinger/nginx.conf` sirve prod en `api.coparentingmx.com`. Flutter (`apps/mobile-flutter/lib/services/api_client.dart:8`) apunta a `coparenting-api.caalisolutions.com` — dominios distintos. Confirmar cual esta realmente live antes de asumir que el mobile app le pega al backend correcto.
