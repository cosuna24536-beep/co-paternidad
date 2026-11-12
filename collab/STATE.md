# Estado compartido (AG + CC) — mantener < 60 líneas

Última actualización: 2026-11-12 · AG

## Snapshot

- Rama `main`.
- Sistema de diseño armonizado quirúrgicamente bajo **app-design (20 reglas anti-AI slop)**:
  - Tokens centralizados en `AppTheme`: `AppSpacing` (escala 4, 8, 12, 16, 24, 32 y helpers `v/h`), `AppRadius` (escala estricta 12 chips, 16 botones/inputs, 24 tiles/cards, 32 sheets) y `AppTypography` (Inter + JetBrains Mono en escala 44, 28, 22, 16, 14, 12).
  - Pantallas y componentes armonizados al 100%: `DashboardScreen`, `ExpensesScreen`, `CalendarScreen`, `MedicalRecordScreen` (OMS + mediciones mono), `TasksScreen`, `SettingsScreen`, `LoginScreen` (flujo 2FA mono/radio 24), `CustodyBanner`, `CustodySwapCard` y `Tactile3DButton`.
  - Calidad: 0 issues en `flutter analyze`, 20/20 tests passing en `flutter test`.
- Galería Google Play Store v1.2.3: Reemplazadas y subidas a Play Console las 6 láminas HD con tipografía calibrada, respiro superior de 140px, status bar 9:41 nórdica y cero solapes con el mockup (Edit ID 17006254860599530961 confirmado).

## Locks

- Ninguno.

## Haciendo

- Libre para nuevas tareas o siguiente ciclo de release.

## Siguiente

- Próxima release de app debe incluir: fix pantalla negra Ficha Médica (50721a8), hotfix de API d23d2fe y armonización UI/UX completa de 20 reglas maestras.
- Reels v2 aprobados por el usuario (finales); mp4 en marketing/reels-remotion/out/.

## Bloqueado / en espera

- Nada bloqueado.

## Decisiones

- 2026-11-12 — Implementación estricta de las 20 reglas maestras de Zee UI/UX (`app-design`): 4 radios (12, 16, 24, 32), 6 gaps (4, 8, 12, 16, 24, 32), tipografía dual Inter/JetBrains Mono, números mono tabulares y 1 solo botón primario por vista.
