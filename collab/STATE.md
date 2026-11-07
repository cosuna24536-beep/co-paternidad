# Estado compartido (AG + CC) — mantener < 60 líneas

_Última actualización: 2026-11-07 · AG_

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Release 1.2.0 (53) en Producción Google Play.
- Hardening y Auditoría OWASP API Top 10 completados y desplegados en `codex-servidor`.
- Landing page oficial rediseñada con mockup 3D dual, comparativa WhatsApp, pestañas de features y desplegada en Cloudflare Pages (`coparentingmx.caalisolutions.com`).
- Catálogo de skills (90 skills globales + 5 locales) verificado: 0 errores de frontmatter y BOM normalizado.

## Locks

_(ninguno activo)_

## Haciendo

_(inactivo / esperando instrucciones)_

## Siguiente

- Monitorear logs de producción y métricas en Google Play.

## Bloqueado / en espera

_(nada bloqueado)_

## Decisiones

- 2026-11-07 — Hardening OWASP API Top 10 completado y desplegado:
  1. Criptografía JWT: Forzado `algorithm: 'HS256'` en emisión y `algorithms: ['HS256']` en verificación (inmune a ataque `none` o manipulación de algoritmos asimétricos).
  2. BOLA / IDOR: Validado `requireActiveMember(familyId, user.id)` en todas las 58 rutas `/families/:familyId/*`, cerrando brechas en `tone-check` y `swaps/:swapId/cancel`.
  3. Anti-Abuse / Rate Limiting: Limitadores de tasa aplicados en `/auth/login` (10/min), `/auth/register` (10/min), `/auth/change-password` (5/min), `/auth/password-reset` (5/min) y `/families/:familyId/ai/biff-swap` (15/min).
  4. Cabeceras HTTP: Reforzado Helmet con CSP restrictiva, Cross-Origin-Resource-Policy (`cross-origin`) y Referrer-Policy (`strict-origin-when-cross-origin`).
  5. Automatización: Creado `test/security_owasp_audit.test.ts` con 6 tests de penetración pasando al 100%. Desplegado en caliente a contenedor `coparenting-api`.
