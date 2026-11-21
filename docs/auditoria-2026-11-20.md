# Auditoria CoParenting MX - 2026-11-20 (CC)

Alcance cubierto: revision estatica de manifest/gradle, secretos en git, API (auth, IDOR, webhook, subidas), dependencias, analyze/tests, captura de Inicio en A55. NO cubierto: recorrido completo pantalla por pantalla en A55 (solo Inicio), RLS/permisos de BD (sin acceso de lectura usado), APK release/R8, escaner de secretos dedicado (se uso git grep con patrones).

## Corregido (commit local, sin desplegar)
- P1 android:allowBackup activo por defecto (confirmado en el A55: flags ALLOW_BACKUP). Ahora false. Test: test/audit_hardening_test.dart. Requiere nuevo build para tener efecto.
- P1 npm audit: zod (alto, DoS por memoria) y fast-uri (moderado) -> npm audit fix en apps/api/package-lock.json; 0 vulnerabilidades. tsc OK, swap-expiry 5/5.
- P2 token FCM se imprimia completo en logs (notification_service.dart:191). Ahora solo ok/null.

## Propuestas (requieren decision o despliegue)
- P1 Build debug firmado con la llave de release (android/app/build.gradle.kts, buildTypes.debug). Un APK debug (DEBUGGABLE) circulando tiene la identidad de produccion. Propuesta: firma debug propia y agregar su SHA-256 a Google Sign-In/assetlinks.
- P1 JWT 30 dias sin revocacion: requireAuth (server.ts:3660) solo verifica firma; cambiar contrasena o quitar dispositivo no invalida tokens. Propuesta: claim de version (token_version en users) o consultar user_devices.
- P2 GET /auth/device-challenges/:id/status (server.ts:376) emite un token nuevo en cada consulta mientras el reto este 'approved'. Propuesta: marcar 'consumed' tras la primera entrega; rate limit propio.
- P2 Token por query string en /files/:id/download (server.ts:3664): queda en logs de proxy. Propuesta: URL firmada de corta vida.
- P2 Subidas: tipo MIME lo declara el cliente (image/* incluye svg). Mitigado por content-disposition attachment + helmet. Propuesta: validar magic bytes y excluir svg.
- P2 Webhook RevenueCat (server.ts:2531): sin control de orden/idempotencia por event id ni event_timestamp_ms; un evento viejo reentregado puede pisar el estado nuevo. Auth con timingSafeEqual correcta.
- P2 Historial git contiene la llave Groq vieja (d352105, ya rotada) - sin accion. google-services.json esta versionado: confirmar que la API key de Firebase tiene restriccion por paquete+SHA en Google Cloud. La llave publica de RevenueCat (goog_) en purchases_service.dart es publica por diseno.
- P2 UI Inicio (aud_00_inicio.png): importes sin separador de miles ($1275), etiqueta de familia truncada ('Familia ...') junto a la pildora Plus.
- P2 Paquetes Flutter: 94 con versiones nuevas incompatibles; revisar con flutter pub outdated.

## Sin hallazgos
Autorizacion por familia: las consultas por id llevan family_id y requireActiveMember; premium/limites de IA se calculan en servidor desde subscriptions. Cabeceras helmet y HSTS presentes; assetlinks.json publicado; sin cleartext (sin networkSecurityConfig, target 36).
