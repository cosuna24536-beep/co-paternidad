# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-10 · AG

## Snapshot

- Rama `main`, árbol sincronizado con `origin/main`.
- Release 1.2.0 (53) en Producción Google Play.
- Facturación Google Cloud verificada y activa (`01DE7F-8EC823-DF64FC`).
- APIs `firebasecrashlytics` y `playintegrity` habilitadas en GCP y añadidas a restricciones de API Keys.
- Hardening y Auditoría OWASP API Top 10 completados y desplegados en `codex-servidor`.
- Landing page oficial rediseñada con mockup 3D dual y desplegada en Cloudflare Pages (`coparentingmx.caalisolutions.com`).
- Catálogo de skills (90 skills globales + 5 locales) verificado: 0 errores de frontmatter y BOM normalizado.

## Locks

- Ninguno activo

## Haciendo

- Inactivo / esperando instrucciones

## Siguiente

- Implementar `specs/002-analytics-review-fcm-hardening/plan.md` (v1.2.1+54): firebase_analytics, motor de reseñas PlayServices inteligente y autolimpieza FCM v1.
- Monitorear logs de producción y métricas en Google Play.
- [Usuario] Ejecutar `marketing/campaign/plan-30-dias.md` (10 nov - 9 dic): publicar piezas ya producidas y conseguir 15 reseñas.

## Bloqueado / en espera

- Nada bloqueado

## Decisiones

- 2026-11-09 — Marketing: $0 en pauta hasta tener 10+ reseñas; tope del mes $500 MXN (prueba Meta de tráfico). Motivo: menos de 5 reseñas y la app no tiene analítica, así que no se puede optimizar a instalación. Google Ads en espera.

- 2026-11-07 — Hardening OWASP API Top 10 completado y desplegado:
  1. Criptografía JWT: Forzado `algorithm: 'HS256'` en emisión y `algorithms: ['HS256']` en verificación (inmune a ataque `none` o manipulación de algoritmos asimétricos).
  2. BOLA / IDOR: Validado `requireActiveMember(familyId, user.id)` en todas las 58 rutas `/families/:familyId/*`, cerrando brechas en `tone-check` y `swaps/:swapId/cancel`.
  3. Anti-Abuse / Rate Limiting: Limitadores de tasa aplicados en `/auth/login` (10/min), `/auth/register` (10/min), `/auth/change-password` (5/min), `/auth/password-reset` (5/min) y `/families/:familyId/ai/biff-swap` (15/min).
  4. Cabeceras HTTP: Reforzado Helmet con CSP restrictiva, Cross-Origin-Resource-Policy (`cross-origin`) y Referrer-Policy (`strict-origin-when-cross-origin`).
  5. Automatización: Creado `test/security_owasp_audit.test.ts` con 6 tests de penetración pasando al 100%. Desplegado en caliente a contenedor `coparenting-api`.
