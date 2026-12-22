# Rollback API - reviewedAt en gasto (2026-12-22)

Cambio: `apps/api/src/server.ts` mapper `core/expenses` agrega `reviewedAt: safeIsoString(row.reviewed_at)`. Columna `expenses.reviewed_at` ya existe (migracion 023). Sin migracion nueva. Solo se reemplazo `dist/server.js` y se reconstruyo la imagen `api`.

## Respaldo previo (servidor-ubuntu, 2026-12-22 11:04 hora local PC)
- `~/coparenting/api/dist.bak-pre-reviewedat-20261222_110422` (copia completa de dist previo)
- Imagen previa etiquetada: `deploy-api:pre-reviewedat-20261222_110422` (id sha256:9df42bf9af11...)
- BD: sin cambios de esquema ni datos, no se hizo dump nuevo (ultimo dump P1 en `backups_manual/p1_20261220/`).

## Rollback (solo si health o login fallan)
```
ssh servidor-ubuntu
cd ~/coparenting
rm -rf api/dist && cp -a api/dist.bak-pre-reviewedat-20261222_110422 api/dist
docker tag deploy-api:pre-reviewedat-20261222_110422 deploy-api:latest
cd deploy && docker compose up -d --no-deps --force-recreate api
curl -s -o /dev/null -w '%{http_code}\n' http://127.0.0.1:8080/health   # espera 200
```
Si `compose up` reconstruye la imagen, usar `docker compose up -d --no-deps --no-build --force-recreate api`.

## Verificacion hecha tras el despliegue
health local 200, publico 200, contenedor healthy en caddy_proxy, login reviewer OK (credencial solo desde entorno del contenedor), `GET core/expenses` 200 con clave `reviewedAt` presente (null en gastos sin revisar). Rollback NO ejecutado.
