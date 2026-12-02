# Diseño Fase 5 — Quitar paleta de colores y corregir desplazamiento de Mi Perfil

Fecha: 2026-12-02 · Rama: `main` · Dispositivo: Samsung Galaxy A55 (`RZCXB1WK7MR`, USB, sesión `reviewer@coparentingmx.test` intacta).

---

## 1. Qué se eliminó de Apariencia y cómo quedó el selector

- **Eliminado de `ProfileScreen` (`apps/mobile-flutter/lib/screens/profile_screen.dart`)**:
  - La sección `'Paleta de colores'` completa y las clases privadas `_PaletteTile` y `_Swatch` (los 6 selectores de paleta).
  - La opción `'Sistema'` (`ThemeMode.system`) del `SegmentedButton<ThemeMode>`.
- **Eliminado del sistema de temas (`app_palettes.dart`, `theme_service.dart`, `app_theme.dart`)**:
  - Las 5 paletas alternativas (`produccion`, `menosAzul`, `verdeAzulado`, `coralCalido`, `azulSuave`), junto con `AppPalettes.all`, `AppPalettes.byId` y `AppPalettes.defaultId`.
  - El método `themeService.setPalette(...)`, el estado mutable `_palette`, la rama especial para `produccion` en `AppTheme.onColor` y la lógica de brillo de sistema en `ThemeService`.
- **Cómo quedó**:
  - El selector de `'Tema de la aplicación'` en **Mi Perfil** muestra únicamente **2 opciones**: **Claro** (`ThemeMode.light`) y **Oscuro** (`ThemeMode.dark`).
  - La paleta queda cableada de forma fija a **`AppPalettes.oceano`** (crema cálido + azul océano en claro / Oscuro océano en oscuro), manteniendo `themeService.palette` en solo lectura como `AppPalettes.oceano`.
  - **Migración automática**: en `ThemeService.init()`, cualquier preferencia heredada `user_theme_mode == 'system'` migra automáticamente a `'light'` (`ThemeMode.light`) y se elimina la clave heredada `user_palette_id` de `SharedPreferences`. `setThemeMode` y `toggleTheme` alternan únicamente entre `ThemeMode.light` y `ThemeMode.dark`.

---

## 2. Defecto de desplazamiento encontrado en Mi Perfil y cómo se corrigió

### Causa raíz reproducida en Galaxy A55
- `ProfileScreen` utilizaba `ListView(children: staggerAll([...]))`.
- `ListView` construye y recicla sus hijos de manera perezosa según entran y salen del viewport (+ `cacheExtent`), mientras `staggerAll` envolvía cada sección/tarjeta en un `StaggeredEntry(index: i++)` (`StatefulWidget` con `AnimationController`, sin keep-alive) que inicia con `opacity: 0.0` + `Transform.translate(0, 14)` y un retraso escalonado de hasta `8 × 60 ms = 480 ms` antes de completar los `360 ms` de entrada.
- Al deslizar hacia abajo en el Galaxy A55 (`antes_02_perfil_scroll_salto.png`, tomada 120 ms tras el swipe), los elementos recién montados de la sección **Cuenta** aparecían como un hueco en blanco (`Soporte`, `Cerrar sesión`, `Eliminar cuenta`) o semitransparentes (`Términos de uso`), y al volver arriba las tarjetas recicladas re-animaban desde invisible.
- Adicionalmente, `_loadSecurityState()` ejecutaba 4 lecturas `await` en serie, `MediaQuery.of(context)` suscribía todo el árbol a cualquier cambio de `MediaQueryData`, y cambiar de tema invocaba `setState(() {})` redundante además de `themeService.notifyListeners()`.

### Corrección aplicada (`apps/mobile-flutter/lib/screens/profile_screen.dart`)
1. Se sustituyó `ListView(children: staggerAll([...]))` por `SingleChildScrollView` + `Column(crossAxisAlignment: CrossAxisAlignment.stretch)` sin `StaggeredEntry`, manteniendo todas las tarjetas montadas y listas durante todo el recorrido arriba–abajo–arriba (la transición de entrada de la pantalla sigue cubierta por `AppPageTransitionsBuilder`).
2. Se paralelizó `_loadSecurityState()` con `Future.wait` para reducir las llamadas iniciales a un solo ciclo rápido.
3. Se reemplazó `MediaQuery.of(context).padding.bottom` por `MediaQuery.paddingOf(context).bottom`.
4. Se acotó la reacción al tema con un `ListenableBuilder(listenable: themeService, ...)` únicamente en la tarjeta de **Apariencia**, eliminando el `setState(() {})` redundante de `onSelectionChanged`.
5. Se añadió `clipBehavior: Clip.antiAlias` en las `Card` para evitar desbordes del efecto de toque en esquinas redondeadas durante el scroll.

---

## 3. Verificación técnica y en Galaxy A55

| Comprobación | Resultado |
| :--- | :--- |
| `flutter analyze` | `0 issues` (`No issues found!`, 13.2 s) |
| `flutter test` | `200/200` en verde (suites de tema/paleta/navegación actualizadas y nuevo `test/profile_phase5_test.dart`) |
| APK debug arm64 en A55 (`RZCXB1WK7MR`, USB) — Claro `0.8` | Verificado arriba → medio (120 ms tras swipe) → abajo → arriba: sin huecos en blanco ni elementos fantasma; solo `Claro` y `Oscuro` visibles |
| Galaxy A55 — Oscuro `0.8` | Verificado cambio a Oscuro y recorrido completo arriba–abajo–arriba sin saltos ni cortes |
| Galaxy A55 — Texto grande `font_scale 1.3` | Verificado en Oscuro `1.3` y Claro `1.3` de arriba a abajo y de vuelta: `0` desbordes y `0` cortes |
| `logcat` tras recorrido completo | `0` incidencias (`RenderFlex`, `FlutterError`, `FATAL EXCEPTION`, `E/flutter`) |
| Estado final restaurado en A55 | App al frente en **Inicio**, tema **Claro**, `font_scale 0.8`, TalkBack apagado (`null`), sesión `reviewer@coparentingmx.test` intacta, Chrome sin tocar |

---

## 4. Capturas Antes / Después (`docs/diseno-fase5/`)

- **Antes (build Fase 4 en A55):**
  - `antes_01_perfil_arriba.png` — Mi Perfil arriba con selector `Claro / Oscuro / Sistema` y `Paleta de colores`.
  - `antes_02_perfil_scroll_salto.png` — 120 ms tras swipe hacia abajo: `Términos de uso` semitransparente y hueco en blanco en `Soporte`, `Cerrar sesión` y `Eliminar cuenta`.
  - `antes_03_perfil_abajo.png` — Sección Cuenta estabilizada tras terminar las animaciones escalonadas.
- **Después (build Fase 5 en A55):**
  - Claro `0.8`: `despues_01_perfil_claro_arriba.png`, `despues_02_perfil_claro_scroll_mid.png` (120 ms tras swipe: todas las tarjetas nítidas sin huecos ni fantasmas), `despues_03_perfil_claro_abajo.png`.
  - Oscuro `0.8`: `despues_04_perfil_oscuro_arriba.png`, `despues_05_perfil_oscuro_abajo.png`.
  - Texto `1.3`: `despues_06_perfil_oscuro_1_3.png`, `despues_07_perfil_claro_1_3_arriba.png`, `despues_08_perfil_claro_1_3_abajo.png`.
  - Estado final del dispositivo: `despues_99_estado_final_a55.png`.
