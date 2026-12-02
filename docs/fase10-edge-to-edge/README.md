# Fase 10 — Auditoría forense y corrección restante de borde a borde (`1.2.7+61`)

Fecha: 2026-12-02  
Bundle analizado (origen de avisos): `1.2.6+60` (`En revisión` en Google Play; versión en vivo: `1.2.5+59`)  
Bundle generado localmente (sin subir a Play Store): `1.2.7+61` (`apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`)

---

## 1. Resumen ejecutivo

En la revisión de Google Play Console sobre la versión `1.2.6 (60)`:
- El aviso de optimización DEX **desapareció** (optimización DEX en consola: **Alta, 58%**; confirmado en `r8.json` con `isOptimizationsEnabled: true` y `noOptimizationPercentage: 41.11`).
- Permanecieron dos recomendaciones de borde a borde (*edge-to-edge*) y una nota informativa en el detalle del bundle 60:
  1. **"Es posible que la pantalla de borde a borde no se muestre para todos los usuarios"**
  2. **"Tu app usa APIs o parámetros obsoletos para la pantalla de borde a borde"**
  3. Observación en el distintivo **"Mejorada"** del bundle 60: **"Play no está generando APKs optimizados"**

La auditoría directa sobre el bytecode DEX (`dexdump`), el mapeo R8 (`proguard.map`), el `AndroidManifest.xml` fusionado, los recursos XML fusionados (`mergeReleaseResources`), `dependencies.pb`, `r8.json` y `BundleConfig.pb` del AAB `1.2.6+60` permitió separar exactamente qué correspondía a código propio de la app (corregido en `1.2.7+61`) y qué proviene del motor de Flutter, AndroidX, dependencias de terceros o del propio estado *En revisión* del bundle.

---

## 2. Diagnóstico de la Recomendación 1: *"Es posible que la pantalla de borde a borde no se muestre para todos los usuarios"*

### 2.1. Causas reales en código de la app (corregidas en `1.2.7+61`)
1. **Orden invertido de `enableEdgeToEdge()` en `MainActivity.kt`**:
   En `1.2.6+60`, `MainActivity.onCreate()` llamaba a `enableEdgeToEdge()` **antes** de `super.onCreate(savedInstanceState)`. Al desensamblar `io.flutter.embedding.android.FlutterFragmentActivity.onCreate` (`Lqb/k;::onCreate` en `base/dex/classes.dex`), se comprobó que la clase padre de Flutter invoca inmediatamente después:
   - `Window.setStatusBarColor(0x40000000)` (en `SDK_INT < 35`)
   - `View.setSystemUiVisibility(1280)` (`0x500 = SYSTEM_UI_FLAG_LAYOUT_STABLE | SYSTEM_UI_FLAG_LAYOUT_FULLSCREEN`) en todas las APIs.
   Esto sobrescribía los flags y colores de ventana establecidos por `enableEdgeToEdge()` hasta que el motor Dart aplicaba `SystemChrome`. Además, `EdgeToEdgeApi35` deja `isNavigationBarContrastEnforced = true` cuando `navigationBarStyle` usa `SystemBarStyle.auto` sin anulación explícita.
2. **Falta de variantes `values-v30` y `values-night-v30` para `windowLayoutInDisplayCutoutMode`**:
   `styles.xml` y `values-night/styles.xml` no declaraban `android:windowLayoutInDisplayCutoutMode="always"` para API 30+, por lo que dependían únicamente del ajuste en runtime tras `enableEdgeToEdge()`. En Android 15+ (`targetSdkVersion="36"`), `always` es el único modo vigente no obsoleto para ventanas no flotantes.
3. **Visores a pantalla completa con `SystemUiOverlayStyle.light`**:
   `diary_screen.dart` (visor multimedia) y `receipt_hero.dart` (visor de comprobante) pasaban `SystemUiOverlayStyle.light` al `AppBar`, omitiendo `systemNavigationBarColor: Colors.transparent`, `systemNavigationBarDividerColor: Colors.transparent`, `systemNavigationBarIconBrightness: Brightness.light` y `systemNavigationBarContrastEnforced: false`.

### 2.2. Factores externos al código de la app (no modificables en la app)
1. **Estado en revisión de `1.2.6 (60)`**: La versión activa para usuarios finales en producción seguía siendo `1.2.5 (59)` (que no incluía `enableEdgeToEdge()`).
2. **Ofuscación e inlining de R8 sobre `EdgeToEdge` + llamadas de `FlutterFragmentActivity`**:
   En `proguard.map`, `androidx.activity.EdgeToEdge` se ofusca a `d.p` y R8 inlinea `EdgeToEdge.enable(...)` dentro de `MainActivity.onCreate`, mientras `FlutterFragmentActivity.onCreate` (`qb.k`) mantiene la llamada a `setSystemUiVisibility(1280)`. Es una limitación conocida del analizador estático de Play Console en aplicaciones Flutter con `targetSdk >= 35` (`flutter/flutter#169810`, `#175262`, `#183372`), clasificada como recomendación informativa no bloqueante.
3. **Actividades secundarias de SDKs/plugins en el `AndroidManifest.xml` fusionado**:
   El manifiesto fusionado declara actividades externas que no pertenecen al código de la app y no llaman a `enableEdgeToEdge()`:
   - `io.flutter.plugins.urllauncher.WebViewActivity`
   - `androidx.credentials.playservices.controllers.identityauth.HiddenActivity`
   - `androidx.credentials.playservices.controllers.identitycredentials.IdentityCredentialApiHiddenActivity`
   - `com.revenuecat.purchases.amazon.purchasing.ProxyAmazonBillingActivity`
   - `com.revenuecat.purchases.SimulatedStoreErrorDialogActivity`
   - `com.android.billingclient.api.ProxyBillingActivity` y `ProxyBillingActivityV2`
   - `com.google.android.gms.auth.api.signin.internal.SignInHubActivity`
   - `com.google.android.gms.common.api.GoogleApiActivity`
   - `com.google.android.play.core.common.PlayCoreDialogWrapperActivity`

---

## 3. Diagnóstico de la Recomendación 2: *"Tu app usa APIs o parámetros obsoletos para la pantalla de borde a borde"*

**Conclusión verificada en bytecode y recursos XML:** el código propio de CoParenting MX (`MainActivity.kt`, `AndroidManifest.xml` y `res/values*/styles.xml`) **no invoca ni declara ninguna API o parámetro obsoleto** de borde a borde. Todas las ocurrencias detectadas en `base/dex/classes.dex` y `mergeReleaseResources` de `1.2.6+60` provienen del motor de Flutter 3.47.0, AndroidX o dependencias de terceros (por lo que no deben ocultarse ni parchearse de forma artificial):

### 3.1. Referencias en bytecode (`base/dex/classes.dex` + `proguard.map`)

| API / Parámetro obsoleto | Clase original (`ofuscada`) | Origen | Nota técnica |
| :--- | :--- | :--- | :--- |
| `Window.setStatusBarColor` | `io.flutter.plugin.platform.PlatformPlugin` (`g::a`) | Flutter Engine 3.47.0 | Protegida con `if (SDK_INT < 35)` en runtime (`if-ge v5, v4`) |
| `Window.setNavigationBarColor` | `io.flutter.plugin.platform.PlatformPlugin` (`g::a`) | Flutter Engine 3.47.0 | Protegida con `if (SDK_INT < 35)` en runtime |
| `Window.setNavigationBarDividerColor` | `io.flutter.plugin.platform.PlatformPlugin` (`g::a`) | Flutter Engine 3.47.0 | Protegida con `if (SDK_INT >= 28 && SDK_INT < 35)` |
| `Window.setStatusBarContrastEnforced` / `setNavigationBarContrastEnforced` | `io.flutter.plugin.platform.PlatformPlugin` (`g::a`) | Flutter Engine 3.47.0 | Protegida con `if (SDK_INT >= 29)` |
| `View.setSystemUiVisibility` | `PlatformPlugin` (`g::b`), `PlatformViewsController$1` (`p::n`), `FlutterFragmentActivity` (`qb.k::onCreate`) | Flutter Engine 3.47.0 | Usada por el embedding y `SystemChrome` de Flutter 3.47.0 |
| `Window.setStatusBarColor` | `io.flutter.embedding.android.FlutterFragmentActivity` (`qb.k::onCreate`) | Flutter Engine 3.47.0 | Protegida con `if (SDK_INT < 35)` |
| `Window.setStatusBarColor`, `setNavigationBarColor`, `setNavigationBarContrastEnforced`, `setStatusBarContrastEnforced` | `androidx.activity.EdgeToEdgeApi23` (`d.q`), `Api26` (`d.r`), `Api29` (`d.t`), `Api35` (`d.v`) | `androidx.activity:activity-ktx:1.12.4` | Dispatch por versión de Android; en API 35 `Api35` solo evita colores si el layout no fuerza ventanas flotantes |
| `WindowManager.LayoutParams.layoutInDisplayCutoutMode` | `androidx.activity.EdgeToEdgeApi28` (`d.s::b` = `1`/`SHORT_EDGES`), `EdgeToEdgeApi30` (`d.u::b` = `3`/`ALWAYS`) vía `o0::g` | `androidx.activity:activity-ktx:1.12.4` | En API >= 30 solo se ejecuta `EdgeToEdgeApi30` (`ALWAYS`) |
| `Window.setDecorFitsSystemWindows`, `View.setSystemUiVisibility` | `BuildCompat$Api30Impl` (`c0.b`), `WindowInsetsControllerCompat$Impl23/26/30` (`g0.y1`, `z1`, `a2`), `_COROUTINE._BOUNDARY` (`a.a::O`) | `androidx.core:core-ktx:1.18.0` | Compatibilidad estándar de Jetpack WindowInsets |
| `View.setSystemUiVisibility` | `com.google.android.play.core.common.PlayCoreDialogWrapperActivity` (`onCreate`) | Play Core (`in_app_review` / `in_app_update`) | Diálogo transparente de Play Core |

### 3.2. Atributos en XML y manifiesto fusionados (`mergeReleaseResources` y `processReleaseMainManifest`)

| Atributo detectado | Componente / Estilo | Dependencia origen |
| :--- | :--- | :--- |
| `android:fitsSystemWindows="true"` | `HiddenActivity`, `IdentityCredentialApiHiddenActivity` | `androidx.credentials:credentials-play-services-auth:1.6.0` (vía `google_sign_in`) |
| `android:windowTranslucentStatus="true"`, `android:windowTranslucentNavigation="true"`, `android:statusBarColor="@android:color/transparent"` | `@style/Theme.Hidden` | `androidx.credentials:credentials-play-services-auth:1.6.0` |
| `android:statusBarColor`, `android:navigationBarColor` (`values-v21`) | `@style/ProxyAmazonBillingActivityTheme` | `com.revenuecat.purchases:purchases-store-amazon:9.29.0` (vía `purchases_flutter`) |

*(Nota: en Flutter Dart, `AppTheme.systemOverlayStyle` conserva `statusBarColor: Colors.transparent` y `systemNavigationBarColor: Colors.transparent` porque en Android <= 14 siguen siendo necesarios y en Android 15+ Flutter 3.47.0 ya los omite automáticamente mediante `if (SDK_INT < 35)` en `PlatformPlugin`.)*

---

## 4. Observación adicional: *"Play no está generando APKs optimizados"* (distintivo *"Mejorada"* del bundle 60)

Al inspeccionar los metadatos del AAB `1.2.6+60` se comprobó que el bundle está correctamente configurado para distribución dinámica de Google Play:
- **`BundleConfig.pb` (`bundletool 1.18.3`)**: configuración estándar de App Bundle sin desactivar divisiones (*splits* por ABI, densidad de pantalla e idioma activos por defecto), librerías nativas descomprimidas con alineación de página de 16 KB (`PAGE_ALIGNMENT_16K`) y soporte de archivado (`store_archive`).
- **`BUNDLE-METADATA/com.android.tools/r8.json`**: optimización DEX activa (`isOptimizationsEnabled: true`, `noOptimizationPercentage: 41.11` -> ~58.89% optimizado; `7.90 MB` de DEX sin comprimir, `< 10 MB`).
- **Perfiles ART embebidos**: `BUNDLE-METADATA/com.android.tools.build.profiles/baseline.prof` (`4,428` B) y `baseline.profm` (`584` B).

**Significado:** no es un error de R8/DEX ni un defecto del AAB (por eso ya no aparece como aviso de DEX y la consola muestra optimización DEX *Alta, 58%*). El detalle del distintivo **"Mejorada"** indica si Google Play ya generó/sirvió los APKs derivados optimizados para ese bundle; mientras el bundle `60` permanezca **"En revisión"** (sin haberse publicado a producción en reemplazo de `1.2.5 (59)`), Play aún no genera ni despliega los APKs optimizados de distribución activa para ese bundle.

---

## 5. Cambios realizados en código (`1.2.7+61`)

1. **[`MainActivity.kt`](../../apps/mobile-flutter/android/app/src/main/kotlin/com/coparentingmx/app/MainActivity.kt)**:
   - Se invoca `super.onCreate(savedInstanceState)` **antes** de `enableEdgeToEdge(...)` para evitar que `FlutterFragmentActivity.onCreate()` sobrescriba la configuración de ventana con `setSystemUiVisibility(0x500)` y `setStatusBarColor(0x40000000)`.
   - Se configura explícitamente `SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT)` para barra de estado y de navegación, y `window.isNavigationBarContrastEnforced = false` en `Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q`.
2. **[`values-v30/styles.xml`](../../apps/mobile-flutter/android/app/src/main/res/values-v30/styles.xml)** y **[`values-night-v30/styles.xml`](../../apps/mobile-flutter/android/app/src/main/res/values-night-v30/styles.xml)**:
   - Añaden `<item name="android:windowLayoutInDisplayCutoutMode">always</item>` tanto a `LaunchTheme` como a `NormalTheme` para API >= 30, sin atributos obsoletos.
3. **[`diary_screen.dart`](../../apps/mobile-flutter/lib/screens/diary_screen.dart)** y **[`receipt_hero.dart`](../../apps/mobile-flutter/lib/widgets/receipt_hero.dart)**:
   - Reemplazan `SystemUiOverlayStyle.light` por `AppTheme.systemOverlayStyle(true)` en los visores fullscreen oscuros para mantener transparencia y contraste homogéneos en ambas barras.
4. **[`edge_to_edge_and_insets_test.dart`](../../apps/mobile-flutter/test/edge_to_edge_and_insets_test.dart)**:
   - Amplía la cobertura verificando `AppTheme.systemOverlayStyle(true)` completo en el visor ampliado de `ReceiptHero`, el orden `super.onCreate` -> `enableEdgeToEdge(` + `isNavigationBarContrastEnforced = false` en `MainActivity.kt`, la presencia de `always` en `values-v30`/`values-night-v30`, y la ausencia de atributos obsoletos en los XML propios.
5. **[`pubspec.yaml`](../../apps/mobile-flutter/pubspec.yaml)**:
   - Incremento de versión de `1.2.6+60` a **`1.2.7+61`**.
   - *(Intacto sin modificaciones: `proguard-rules.pro` y configuración R8/DEX en `build.gradle.kts`.)*

---

## 6. Verificación local de `1.2.7+61`

- `flutter analyze`: **`No issues found!`** (`0` errores/avisos).
- `flutter test`: **`212/212`** pruebas en verde (incluye 5/5 en `test/edge_to_edge_and_insets_test.dart`).
- **Bytecode `MainActivity::onCreate` en `1.2.7+61`**: verificado con `dexdump` que `invoke-super ... Lqb/k;.onCreate` ocurre en `0000`, seguido de `enableEdgeToEdge(...)` (`d.p` / `n1.J` y `n1.b`) y `window.setNavigationBarContrastEnforced(false)` (`00a3`).
- **Recursos fusionados**: `values-v30` y `values-night-v30` contienen `android:windowLayoutInDisplayCutoutMode="always"`.
- **R8 y tamaño DEX**: `r8.json` conserva `isOptimizationsEnabled: true`, `noOptimizationPercentage: 41.11` (~58.89% optimizado), `noShrinkingPercentage: 40.48`, `noObfuscationPercentage: 40.52`, DEX total **`8,281,016` bytes (`7.90 MB`)** (`classes.dex`: `8,076,708` B, `classes2.dex`: `204,308` B).
- **Artefacto AAB `1.2.7+61` (`apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`)**:
  - Tamaño: **`87,262,286` bytes (`83.22 MB`)**
  - SHA-1: **`B3F4012FE1BDA042C31844EDD1D791741BAD9680`**
  - SHA-256: **`3DF6087AA40D50E282E2DB32467B7AE9FB145DDC455A0B584D61911A74CDF2C6`**
  - Firma (`jarsigner -verify -verbose -certs`): **`jar verified.`** (`CN=CoParenting MX, OU=Mobile, O=CA Solutions, L=CDMX, ST=CDMX, C=MX`, `SHA384withRSA` / `SHA256withRSA`).
  - `AndroidManifest.xml` fusionado: `versionCode="61"`, `versionName="1.2.7"`, `minSdkVersion="24"`, `targetSdkVersion="36"`.

---

## 7. Pendiente para confirmar tras futura publicación (decisión de Cesar)

- Esta corrida **no sube el AAB a Play Store** ni modifica el Galaxy A55.
- Al publicar `1.2.6 (60)` o subir `1.2.7 (61)` cuando Cesar lo autorice:
  1. Confirmar si el escáner de Play Console retira *"Es posible que la pantalla de borde a borde no se muestre para todos los usuarios"* al procesar el orden corregido en `MainActivity.kt` y la variante `values-v30`.
  2. Confirmar que el distintivo **"Mejorada"** pasa a mostrar APKs optimizados generados una vez que la versión deje el estado *"En revisión"* y entre en distribución activa.
  3. Tener presente que la recomendación de *"APIs o parámetros obsoletos"* seguirá dependiendo de futuras actualizaciones de Flutter Engine (`PlatformPlugin` / `FlutterFragmentActivity`) y de `androidx.credentials` / `purchases-store-amazon`, y **no bloquea la revisión ni publicación**.
