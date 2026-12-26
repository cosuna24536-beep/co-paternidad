# CoParenting MX — Instrucciones para Claude

## Colaboración con Antigravity (AG)

Trabajas en paralelo con otro agente. Protocolo en `collab/PROTOCOL.md`.
NO leer `collab/STATE.md` ni `collab/LOG.md` completos (100+ KB, quema tokens):
solo si la tarea lo exige, leer las ultimas 80 lineas. El estado vigente esta
abajo en este archivo + git status/log.
Al terminar un turno: anade una linea a `collab/LOG.md`.

## Estructura del proyecto

```
apps/
  mobile-flutter/   # App Flutter 3.12 (Android + iOS)
    lib/
      screens/      # Pantallas (usar /flutter-screen para crear nuevas)
      widgets/      # Componentes reutilizables
      services/     # Llamadas a la API
      models/       # Modelos de datos
      theme/        # Colores, tipografía, estilos — SIEMPRE leer antes de tocar UI
  api/              # Backend Fastify 5 + TypeScript + PostgreSQL
    src/
      server.ts     # Entry point
      db.ts         # Pool de conexiones
      migrations/   # Migraciones SQL
scripts/            # Scripts de utilidad (deploy, Play Console, backup)
marketing/          # Landing page, videos, campañas
  flow-references/  # Screenshots reales Samsung A55 para marketing
  video-drafts/     # Reels generados programáticamente
```

## Reglas críticas (no negociables)

- **NO compilar AAB ni subir a Play Console** sin autorización explícita del usuario
- **NO editar** `.env`, `google-services.json`, `GoogleService-Info.plist` ni `keystore.jks`
- **NO ejecutar** `upload_to_play_console.py` ni `promote_to_production.py` sin confirmación
- Para deploy local usar `/deploy-local` — nunca `flutter build` directamente

## Stack técnico

| Capa | Tecnología |
|------|-----------|
| App móvil | Flutter 3.12 · Dart SDK ^3.12.0 |
| Backend | Fastify 5 · TypeScript 6 · Node.js |
| Base de datos | PostgreSQL (cliente `pg`) |
| Auth | Google Sign-In + JWT (`jsonwebtoken`) |
| Push / Crashes | Firebase (Messaging, Crashlytics) |
| Monetización | RevenueCat (`purchases_flutter` v9) |
| Almacenamiento seguro | `flutter_secure_storage` para tokens |
| Marketing videos | Python + Pillow + FFmpeg (v1) / Remotion (v2) — nunca IA generativa tipo Veo/Flow |

## Convenciones Flutter

- Colores y tipografía: leer `lib/theme/` antes de cualquier cambio de UI
- Pantallas nuevas: usar skill `/flutter-screen`
- Services: async/await, siempre manejar errores HTTP con try/catch
- Nunca hardcodear hex, strings de UI ni URLs de API en widgets

## Convenciones API (Fastify/TypeScript)

- Queries SQL: usar siempre parámetros (`$1`, `$2`) — nunca interpolación
- Validación de entrada: Zod en todos los endpoints
- Auth: middleware antes del handler, nunca `jwt.decode()` para validar
- Webhooks RevenueCat: validar header `X-RevenueCat-Webhook-Auth`

## Dispositivos de prueba

- Samsung Galaxy S22 · ADB ID: `R5CTA0VZZ8B`
- Samsung Galaxy A55 · ADB ID: `RZCXB1WK7MR` (también referencia visual para marketing)
- Oppo A38 (CPH2579) · ADB ID: `PVS8DIOBGEYPCQ8T` · 4GB RAM · Android 15 · density 272

## Skills disponibles

| Skill | Uso |
|-------|-----|
| `/deploy-local` | Build APK debug + instalar en S22 y A55 |
| `/flutter-screen` | Nueva pantalla siguiendo convenciones del proyecto |
| `/flutter-uiux-polish` | Directrices de UI/UX, tokens de diseño, háptica y empty states |
| `/flutter-performance-profiling` | Optimización de jank, memoria y framerate (A55 / Oppo A38) |
| `/security-pii-auditor` | Blindaje de seguridad en Fastify/Postgres y privacidad de menores |
| `/play-console-devops` | Pipeline estricto de incremento de versión, build AAB y release |
| `ad-creative` | Performance marketing, ganchos de conversión y creativos publicitarios Meta/Google |
| `email-systems` | Arquitectura de correos transaccionales, entregabilidad (SPF/DKIM) y plantillas |
| `uiux-designer` | Tokens visuales, diseño no-adversarial, contraste WCAG y paletas claro/oscuro |
| `mobile-developer` | Patrones de producción Flutter, arquitectura en capas y prevención de fugas |
| `sql-optimization` | Análisis EXPLAIN, diseño de índices compuestos/parciales y transacciones concurrentes |

## Subagentes disponibles

| Agente | Cuándo usarlo |
|--------|---------------|
| `security-reviewer` | Al modificar auth, JWT, webhooks RevenueCat o queries SQL |

## Estado vigente (2026-12-25)

- Produccion servida: 1.2.8+62 desde 2026-12-03. La 1.2.9+63 se envio a
  revision de Google para produccion el 2026-12-24, rollout 100%,
  publicacion automatica si se aprueba. No reenviar sin orden.
- Lote Postel aplicado 2026-12-24 sin commitear (parser de montos pegados en
  gasto/escuela/mediciones, selector nativo de fecha de vacunas):
  analyze limpio, 587/587 tests, un solo APK debug. Arbol con 11 entradas
  incluido pubspec.yaml. Sin push/AAB/Play sin orden.
- Colores de produccion fijos oscuro azul 1D4ED8/3B82F6, no recolorear.
- Planes por familia: Gratis $0, Esencial $69/mes o $599/ano, Plus IA
  $119/mes o $899/ano, prueba 7 dias, preseleccion en Esencial.
- IA: Groq, Gemini gratis en 429, fallback local, Cloudflare ultimo recurso.
- Marketing en espera hasta que Cesar avise; $0 en anuncios hasta 10 resenas.
- iOS en stand by hasta que Cesar pueda pagar Apple Developer; no re-preguntar.
- Instalar en A55 con adb install --user 0, sin clon en usuario 95.
  Un solo APK, reemplaza al anterior, sin duplicados.
- GitHub solo respaldo, sin push sin orden. Nunca secretos en el repo.

- Migracion 030 ya aplicada y desplegada el 2026-12-26; no repetirla.
  Si una tarea depende de ella, verificar en el servidor (ssh
  servidor-ubuntu) que el esquema ya la incluye y seguir con lo demas.

## Puente de contexto compartido (Nala <-> Claude Code)
- Al arrancar, leer el estado vigente en `D:\03_Proyectos\_contexto-compartido\co-paternidad.md` y las decisiones globales en `D:\03_Proyectos\_contexto-compartido\decisiones.md`. Esa es la fuente de estado compartida con Nala; no re-explorar el repo para reconstruirlo.
- Al cerrar la corrida o tomar una decision con Cesar, actualizar ese archivo de estado: fecha, que cambio y pendientes, podando lo viejo para mantenerlo bajo 50 lineas.
- Protocolo completo en `D:\03_Proyectos\_contexto-compartido\README.md`.

