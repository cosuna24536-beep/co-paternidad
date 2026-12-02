# Prueba Fase 2 — Onboarding, inicio de sesión y registro en Galaxy A55

- **Fecha**: 2026-12-02
- **Commit base probado**: `56bc5f5` (`[AG] Diseno Fase 2: ilustraciones e iconos SVG a medida + Phosphor completo`, APK debug instalado en el dispositivo)
- **Dispositivo**: Samsung Galaxy A55 por USB (`RZCXB1WK7MR`) · tema claro (`Night mode: no`) · escala de fuente `0.8` · TalkBack apagado (`null`)
- **Cuenta**: `reviewer@coparentingmx.test` (familia `8a7e1840-0188-44a3-89fb-945ca69f0e33`, sin modificar datos familiares)

## 1. Cambios revisados en el commit `56bc5f5`

- `apps/mobile-flutter/lib/screens/onboarding_screen.dart` (13 líneas: +7/-6): importa `phosphoricons_flutter` y migra 6 iconos Material a Phosphor Regular (`family_restroom` → `usersThree`, `calendar_month_rounded` → `calendarDots`, `account_balance_wallet_rounded` → `wallet`, `smart_toy_rounded` → `robot`, `card_giftcard_rounded` → `gift` en la lámina 5 y `arrow_forward` → `arrowRight` en el botón principal).
- `apps/mobile-flutter/lib/screens/login_screen.dart` (17 líneas: +9/-8): importa `phosphoricons_flutter` y migra `error_outline` → `warningCircle`, `alternate_email_rounded` → `at`, `lock_outline_rounded` → `lock`, `visibility_outlined`/`visibility_off_outlined` → `eye`/`eyeSlash`, `fingerprint_rounded` → `fingerprint`, `pin_outlined` → `key`, `phonelink_lock_rounded` → `lockKey`.
- `apps/mobile-flutter/lib/screens/register_screen.dart` (11 líneas: +6/-5): importa `phosphoricons_flutter` y migra `person_outline` → `user`, `email_outlined` → `envelope`, `lock_outline` → `lock`, `visibility_outlined`/`visibility_off_outlined` → `eye`/`eyeSlash`.

## 2. Flujo observado al cerrar sesión

1. Desde **Inicio**, al abrir **Mi Perfil** (`ProfileScreen`) y tocar **Cerrar sesión**, se abre el diálogo `¿Cerrar sesión?` con el icono Phosphor `signOut` y los botones **Cancelar** y **Salir**.
2. Al confirmar **Salir**, `showLogoutConfirmationDialog` ejecuta `authService.signOut()` y redirige directamente a `LoginScreen` (no a `OnboardingScreen`).
3. Al reiniciar la app en frío sin sesión activa (`SplashScreen` → `hydrateCurrentUser() == null`), la app abre `OnboardingScreen` con las 5 láminas completas.

## 3. Resultado pantalla por pantalla (tema claro, `font_scale 0.8`)

| Paso | Pantalla / Estado | Captura | Resultado visual |
| :--- | :--- | :--- | :--- |
| 1 | Diálogo de confirmación `¿Cerrar sesión?` | `01_dialogo_cerrar_sesion.png` | Icono `signOut` y botones `Cancelar` / `Salir` nítidos, centrados, sin cortes ni desbordes |
| 2 | `LoginScreen` tras cerrar sesión | `02_login_tras_logout.png` | Iconos Phosphor `at`, `lock` y `eye` alineados; tarjetas y botones completos sin desbordes |
| 3 | Onboarding 1: `Bienvenido a CoParenting MX` | `03_onboarding_1_bienvenida.png` | `CoParentingLogo` con resplandor centrado en tarjeta blanca, botón `Siguiente` con `arrowRight` |
| 4 | Onboarding 2: `Organización Total` | `04_onboarding_2_organizacion.png` | Ilustración `onboarding_calendar.png` contenida sin cortes, texto legible e indicador 2/5 activo |
| 5 | Onboarding 3: `Gastos Transparentes` | `05_onboarding_3_gastos.png` | Ilustración `onboarding_expenses.png` íntegra sin cortes ni desbordes, indicador 3/5 activo |
| 6 | Onboarding 4: `Mediación Inteligente` | `06_onboarding_4_mediacion.png` | Ilustración `onboarding_ai.png` íntegra (`aiFeatureEnabled = true`), indicador 4/5 activo |
| 7 | Onboarding 5: `Comienza gratis para tu familia` | `07_onboarding_5_comienza_gratis.png` | Icono Phosphor `gift` (110 px) centrado en color secundario coral/terracota y botón `Comienza gratis` con `arrowRight` |
| 8 | `LoginScreen` desde `Comienza gratis` | `08_login_desde_onboarding.png` | Transición limpia desde Onboarding; todos los campos y acciones visibles |
| 9 | `RegisterScreen` (`Crear Cuenta`) | `09_registro.png` | Iconos Phosphor `user`, `envelope`, `lock` y `eye` nítidos, sin cortes ni desbordes (nota menor: barra de estado del sistema con iconos claros sobre fondo crema) |
| 10 | Inicio tras volver a iniciar sesión | `10_sesion_restaurada_inicio.png` | Sesión restaurada (`Hola, Reviewer`), `Saldo a tu favor $1,275`, custodia y métricas cargadas |

## 4. Inicio de sesión y verificación técnica (`logcat` + estado final)

- **Inicio de sesión por ADB**: exitoso con `reviewer@coparentingmx.test` y contraseña demo del backend (`REDACTED`). El panel Inicio volvió a mostrar **`Hola, Reviewer`**, tarjeta de custodia de Mateo y Sofia, y **`Saldo a tu favor $1,275`** (`Te deben $1,275`, `Debes $0`).
- **Revisión de `logcat`**: `0` crashes (`FATAL EXCEPTION`), `0` excepciones no manejadas de Flutter y `0` desbordes (`RenderFlex overflowed`) durante todo el flujo; FCM y Purchases se reinicializaron y sincronizaron normalmente tras el login.
- **Estado final del Galaxy A55**: app al frente en `com.coparentingmx.app/.MainActivity` (Inicio), tema claro (`Night mode: no`), escala de fuente `0.8`, TalkBack apagado (`null`) y sesión `reviewer@coparentingmx.test` restaurada.
