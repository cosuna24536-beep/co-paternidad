# Fase 9 — Resolución de avisos de Google Play Console (v1.2.6+60)

Fecha: 2026-12-02  
Versión publicada: `1.2.6+60` (`versionCode: 60`, track `production`, Edit ID `03881459893326025329`)

---

## 1. Aviso: "DEX optimization below threshold" (0% de descargas con DEX optimizado)

### Diagnóstico (causa raíz en `1.2.5+59`)
Al inspeccionar el AAB `1.2.5+59` y los artefactos de compilación de R8 se comprobó que **R8 sí estaba habilitado** por el plugin Gradle de Flutter 3.47.0 (`isMinifyEnabled = true`, `isShrinkResources = true`, `proguard.map` de `36.73 MB` y `baseline.prof` de `4,902` B presentes). Sin embargo, el archivo `BUNDLE-METADATA/com.android.tools/r8.json` dentro del AAB reportaba:

- `isOptimizationsEnabled`: `false`
- `noOptimizationPercentage`: `100.0` (0% de código DEX optimizado)
- `noShrinkingPercentage`: `24.86`
- `noObfuscationPercentage`: `24.88`
- Tamaño DEX total sin comprimir: `10,947,164` bytes (`10.44 MB`, superior al umbral de 10 MB de Google Play) distribuidos en 3 archivos (`classes.dex`, `classes2.dex`, `classes3.dex`).

La causa exacta apareció en `apps/mobile-flutter/build/app/outputs/mapping/release/configuration.txt` (líneas 331–336): la dependencia transitiva `com.revenuecat.purchases:purchases-store-amazon:9.29.0` (incluida por `purchases_flutter` para soportar Amazon Appstore) empaquetaba en su `proguard.txt` de consumidor la directiva global `-dontoptimize`, desactivando el 100% de las optimizaciones DEX de R8 en toda la aplicación.

### Corrección aplicada y por qué lo resuelve
1. Se creó [`apps/mobile-flutter/android/app/proguard-rules.pro`](../../apps/mobile-flutter/android/app/proguard-rules.pro) con `-dontwarn com.amazon.**` para evitar avisos por referencias a Amazon en el código compilado (la app solo se distribuye en Google Play y Apple App Store).
2. En [`apps/mobile-flutter/android/app/build.gradle.kts`](../../apps/mobile-flutter/android/app/build.gradle.kts), dentro de `buildTypes.release`, se configuraron explícitamente `isMinifyEnabled = true`, `isShrinkResources = true`, `proguardFiles(getDefaultProguardFile("proguard-android-optimize.txt"), "proguard-rules.pro")` y el filtro de AGP 9:
   ```kotlin
   optimization {
       keepRules {
           ignoreFrom("com.revenuecat.purchases:purchases-store-amazon")
       }
   }
   ```
   Al ignorar las reglas de consumidor de `purchases-store-amazon`, desaparece la directiva `-dontoptimize` global y R8 aplica las optimizaciones de bytecode completas definidas en `proguard-android-optimize.txt`.

### Verificación local en el AAB `1.2.6+60`
En `BUNDLE-METADATA/com.android.tools/r8.json` del AAB compilado (`87,262,454` bytes):
- `isOptimizationsEnabled`: **`true`** (antes `false`)
- `isShrinkingEnabled`: **`true`**
- `isObfuscationEnabled`: **`true`**
- `noOptimizationPercentage`: **`41.11`** → **~58.89% optimizado** (antes `100.0` / 0% optimizado; supera con holgura el mínimo de 25% exigido para febrero de 2027)
- `noShrinkingPercentage`: **`40.48`** (~59.52% reducido)
- `noObfuscationPercentage`: **`40.52`** (~59.48% ofuscado)
- Tamaño DEX total sin comprimir: **`8,281,128` bytes (`7.90 MB`)** en 2 archivos (`classes.dex`: `8,076,820` B, `classes2.dex`: `204,308` B) — una reducción de **`2.67 MB` (`-24.4%`)**, quedando además por debajo de 10 MB.
- `configuration.txt` ya no contiene ninguna directiva activa `-dontoptimize` (la única coincidencia en el archivo pertenece al comentario explicativo de `proguard-rules.pro`).

*(Nota: la desaparición del aviso en el panel de Play Console se confirma únicamente después de que Google procese y publique la versión `1.2.6+60`.)*

---

## 2. Aviso: "Edge-to-edge screen may not show for all users"

### Diagnóstico (causa raíz en `1.2.5+59`)
Flutter 3.47.0 compila con `compileSdk = 36` y `targetSdk = 36` (Android 15+ impone edge-to-edge en API >= 35, pero versiones Android <= 14 no lo activan por defecto). Además, el escáner estático de Play Console busca la invocación explícita a `androidx.activity.EdgeToEdge.enable(...)` en la actividad principal:
1. `MainActivity.kt` extendía `FlutterActivity` (no `ComponentActivity`) y no llamaba a `enableEdgeToEdge()`. En el `proguard.map` de `1.2.5+59`, `androidx.activity.EdgeToEdge` no aparecía incluido.
2. `lib/main.dart` no invocaba `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` al iniciar la app.
3. `AppTheme.systemOverlayStyle(isDark)` solo configuraba propiedades de barra superior (`statusBar*`), sin transparentar ni ajustar el contraste de la barra de navegación inferior (`systemNavigationBar*`, `systemNavigationBarContrastEnforced = false`) para Android <= 14.
4. Tres pantallas sin `AppBar` (`MainScreen`, `SplashScreen`, `SetupAssistantScreen`) carecían de `AnnotatedRegion<SystemUiOverlayStyle>`.
5. Cuatro pantallas (`TrustedDevicesScreen`, `CustodyHistoryScreen`, `CustodyHolidaysScreen` y `TasksScreen`) tenían padding inferior fijo en `ListView` o modal sin sumar `MediaQuery.paddingOf(context).bottom`.

### Corrección aplicada y por qué lo resuelve
1. **[`MainActivity.kt`](../../apps/mobile-flutter/android/app/src/main/kotlin/com/coparentingmx/app/MainActivity.kt)** + **`androidx.activity:activity-ktx:1.12.4`** en `build.gradle.kts`: `MainActivity` pasa a extender `FlutterFragmentActivity` e invoca `enableEdgeToEdge()` en `onCreate` antes de `super.onCreate(savedInstanceState)`, garantizando edge-to-edge nativo en API < 35 y el símbolo esperado por el análisis estático de Play Console.
2. **[`lib/main.dart`](../../apps/mobile-flutter/lib/main.dart)**: invoca `await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);` inmediatamente tras `WidgetsFlutterBinding.ensureInitialized()`.
3. **[`lib/theme/app_theme.dart`](../../apps/mobile-flutter/lib/theme/app_theme.dart)**: conserva intacta la lógica de barra de estado del commit `a7d3263` y añade `systemNavigationBarColor: Colors.transparent`, `systemNavigationBarDividerColor: Colors.transparent`, `systemNavigationBarIconBrightness` acorde al tema y `systemNavigationBarContrastEnforced: false`.
4. **`AnnotatedRegion<SystemUiOverlayStyle>`**: añadido en [`main_screen.dart`](../../apps/mobile-flutter/lib/screens/main_screen.dart), [`splash_screen.dart`](../../apps/mobile-flutter/lib/screens/splash_screen.dart) y [`setup_assistant_screen.dart`](../../apps/mobile-flutter/lib/screens/setup_assistant_screen.dart).
5. **Insets inferiores dinámicos**: añadido `+ MediaQuery.paddingOf(context).bottom` en los `ListView` de [`trusted_devices_screen.dart`](../../apps/mobile-flutter/lib/screens/trusted_devices_screen.dart), [`custody_history_screen.dart`](../../apps/mobile-flutter/lib/screens/custody_history_screen.dart), [`custody_holidays_screen.dart`](../../apps/mobile-flutter/lib/screens/custody_holidays_screen.dart) y en el `ListView.separated` y modal de [`tasks_screen.dart`](../../apps/mobile-flutter/lib/screens/tasks_screen.dart).
6. **Pruebas unitarias y de widgets**: añadido [`test/edge_to_edge_and_insets_test.dart`](../../apps/mobile-flutter/test/edge_to_edge_and_insets_test.dart).

### Verificación local
- `proguard.map` dentro del AAB `1.2.6+60` confirma la presencia de `androidx.activity.EdgeToEdge -> d.p:` e `io.flutter.embedding.android.FlutterFragmentActivity -> qb.k:`.
- `flutter analyze`: `No issues found!` (0 errores).
- `flutter test`: `210/210` pruebas en verde (incluyendo `edge_to_edge_and_insets_test.dart` y `back_navigation_and_status_bar_test.dart`).
- **Pendiente de verificación visual en dispositivo:** la comprobación visual en el Samsung Galaxy A55 queda para después de que la actualización `1.2.6+60` llegue vía Google Play Store (no se tocó el dispositivo ni se desinstaló la sesión real de Cesar). La confirmación definitiva del retiro del aviso en Play Console depende del procesamiento de la nueva versión por parte de Google Play.
