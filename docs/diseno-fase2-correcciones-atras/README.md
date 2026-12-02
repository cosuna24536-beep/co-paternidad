# Correcciones Fase 2 — Barra de estado y botón atrás en Galaxy A55

- **Fecha**: 2026-12-02
- **Dispositivo**: Samsung Galaxy A55 (`RZCXB1WK7MR`, transporte ADB `adb-RZCXB1WK7MR-wLGKgW._adb-tls-connect._tcp`)
- **Configuración de prueba**: tema claro y oscuro (`cmd uimode night no/yes`), escala de fuente `0.8`, TalkBack apagado (`null`)
- **Sesión**: `reviewer@coparentingmx.test` (familia `8a7e1840-0188-44a3-89fb-945ca69f0e33`), mantenida intacta sin cerrar sesión
- **Validación local previa**: `flutter analyze` `0` issues · `flutter test` `189/189` (incluye 6 pruebas nuevas en `test/back_navigation_and_status_bar_test.dart`)

## 1. Cambios verificados

- **Barra de estado (`SystemUiOverlayStyle`)**: helper `AppTheme.systemOverlayStyle(isDark)` aplicado en `appBarTheme` (claro/oscuro) y envuelto con `AnnotatedRegion<SystemUiOverlayStyle>` en `OnboardingScreen`, `LoginScreen` y `RegisterScreen` (además de `systemOverlayStyle: SystemUiOverlayStyle.light` en visores oscuros de `diary_screen.dart` y `receipt_hero.dart`).
- **Botón atrás del sistema (`PopScope` / `keyevent 4`)**:
  - `MainScreen`: regresa primero al historial de pestañas secundarias hacia **Inicio** sin salir de la app; en **Inicio**, el primer toque muestra el aviso `'Pulsa de nuevo para salir'` (2 s, con `Semantics(liveRegion: true)` en `app_motion_extras.dart`) sin salir, y el segundo toque dentro de 2 s ejecuta `SystemNavigator.pop()`.
  - `OnboardingScreen`: retrocede a la lámina anterior cuando `_currentPage > 0`.
  - `LoginScreen`: cancela espera de aprobación de dispositivo si está activa antes de salir.

## 2. Verificación de barra de estado en Galaxy A55

| Pantalla | Tema | Captura | Resultado en A55 |
| :--- | :--- | :--- | :--- |
| Registro (antes) | Claro | `01_registro_antes_claro.png` | Defecto previo: iconos blancos casi invisibles sobre fondo crema |
| Onboarding | Claro | `02_onboarding_despues_claro.png` | Iconos oscuros nítidos sobre fondo crema, contraste correcto |
| Login | Claro | `03_login_despues_claro.png` | Iconos oscuros nítidos sobre fondo crema, contraste correcto |
| Registro | Claro | `04_registro_despues_claro.png` | Iconos oscuros nítidos sobre fondo crema, contraste correcto |
| Registro | Oscuro | `05_registro_despues_oscuro.png` | Iconos blancos nítidos sobre fondo oscuro, contraste correcto |
| Login | Oscuro | `06_login_despues_oscuro.png` | Iconos blancos nítidos sobre fondo oscuro, contraste correcto |
| Onboarding | Oscuro | `07_onboarding_despues_oscuro.png` | Iconos blancos nítidos sobre fondo oscuro, contraste correcto |

## 3. Verificación del botón atrás del sistema (`adb shell input keyevent 4`)

| Caso | Flujo probado en A55 | Captura | Resultado observado |
| :--- | :--- | :--- | :--- |
| Sesión activa inicial | Inicio (`Hola, Reviewer`, saldo `$1,275`) | `08_inicio_sesion_activa.png` | Sesión `reviewer@coparentingmx.test` activa sin cerrar |
| Atrás desde detalle | Gastos → Lista → `Prueba_movimiento` (`Detalle del gasto`) → `keyevent 4` | `09_atras_detalle_abierto.png` → `10_atras_desde_detalle_a_gastos.png` | Vuelve a Gastos (Lista) sin salir (`mCurrentFocus` en `MainActivity`) |
| Atrás desde pestaña secundaria | Gastos → `keyevent 4` | `11_atras_desde_gastos_a_inicio.png` | Vuelve a Inicio (`Hola, Reviewer`) sin salir (`MainActivity`) |
| Atrás en Inicio (1 toque) | Inicio → `keyevent 4` | `12_atras_inicio_un_toque_aviso.png` | Muestra toast `'Pulsa de nuevo para salir'` con barra de progreso SIN salir (`MainActivity`) |
| Atrás en Inicio (doble toque < 2 s) | Inicio → tras >2 s, dos `keyevent 4` separados por `0.6 s` | `13_atras_inicio_doble_toque_salio.png` | Sale al Launcher (`com.sec.android.app.launcher/.activities.LauncherActivity`) |
| Reapertura tras salir | `am start -n com.coparentingmx.app/.MainActivity` | `14_estado_final_inicio.png` | Reabre en Inicio con sesión `reviewer@coparentingmx.test` intacta |
| Atrás en Onboarding | Lámina 2 (`Organización Total`) → `keyevent 4` | — (`uiautomator`) | Retrocede a lámina 1 (`Bienvenido a CoParenting MX`) sin salir |

## 4. `logcat` y estado final

- **`logcat`**: `0` crashes (`FATAL EXCEPTION`), `0` excepciones de Flutter (`FlutterError` / `EXCEPTION CAUGHT BY` / `ErrorWidget`) y `0` desbordes (`RenderFlex overflowed`) durante todas las pruebas.
- **Estado final del Galaxy A55**: APK debug real (`lib/main.dart`) instalado al frente en **Inicio** (`14_estado_final_inicio.png`), tema claro (`Night mode: no`), escala de fuente `0.8`, TalkBack apagado (`null`), sesión `reviewer@coparentingmx.test` intacta, Chrome sin tocar.
