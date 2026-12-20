# Borde a borde en Android 16 (targetSdk 36) — 2026-12-20

Estado: análisis y verificación sin cambios de comportamiento ni de colores. No se
desplegó ni se subió nada a Play Console en esta tarea.

## 1. Contexto y advertencias probables

Play Console marcó 2 advertencias de borde a borde (*edge-to-edge*) para la
próxima versión. No se consultó Play Console en esta tarea (fuera de alcance),
por lo que el diagnóstico se basa en el código actual, el manifiesto fusionado
del build release local y las auditorías previas (`docs/fase9-avisos-play/` y
`docs/fase10-edge-to-edge/`). Las dos advertencias probables son las mismas de
esos ciclos:

1. **"Es posible que la pantalla de borde a borde no se muestre para todos los
   usuarios"**.
2. **"Tu app usa APIs o parámetros obsoletos para la pantalla de borde a
   borde"**.

Ambas son recomendaciones no bloqueantes y su origen actual está en el motor
Flutter, AndroidX y actividades de plugins, no en código propio.

## 2. targetSdk efectivo

- `apps/mobile-flutter/android/app/build.gradle.kts` usa
  `compileSdk = flutter.compileSdkVersion` y `targetSdk = flutter.targetSdkVersion`.
- Flutter 3.47.0 (SDK local `C:/Users/Cesar/flutter`,
  `packages/flutter_tools/gradle/src/main/kotlin/FlutterExtension.kt`):
  `compileSdkVersion = 36`, `minSdkVersion = 24`, `targetSdkVersion = 36`.
- Manifiesto fusionado release local
  (`apps/mobile-flutter/build/app/intermediates/merged_manifest/release/processReleaseMainManifest/AndroidManifest.xml`):
  `android:minSdkVersion="24"`, `android:targetSdkVersion="36"`.
- En Android 16 (API 36) el modo borde a borde es obligatorio y no se puede
  desactivar (`SystemChrome.setEnabledSystemUIMode` en Flutter 3.47 lo documenta
  así; `windowOptOutEdgeToEdgeEnforcement` no aplica como salida en targetSdk 36).

## 3. Lo que ya está hecho en código propio (verificado)

| Punto | Archivo | Estado |
| :--- | :--- | :--- |
| `super.onCreate()` antes de `enableEdgeToEdge()` | `apps/mobile-flutter/android/app/src/main/kotlin/com/coparentingmx/app/MainActivity.kt` (líneas 21-36) | Correcto |
| Barras transparentes claras/oscuras con `SystemBarStyle.auto(Color.TRANSPARENT, Color.TRANSPARENT)` | `MainActivity.kt` (27-36) | Correcto |
| `window.isNavigationBarContrastEnforced = false` en API >= 29 | `MainActivity.kt` (37-39) | Correcto |
| `SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge)` | `apps/mobile-flutter/lib/main.dart` línea 41 | Correcto |
| `AppTheme.systemOverlayStyle(isDark)` con barras transparentes, contraste no forzado e iconos según tema | `apps/mobile-flutter/lib/theme/app_theme.dart` (161-172) | Correcto |
| `AnnotatedRegion<SystemUiOverlayStyle>` en pantallas clave y `AppBarTheme.systemOverlayStyle` en ambos temas | `main_screen.dart`, `login_screen.dart`, `onboarding_screen.dart`, `register_screen.dart`, `splash_screen.dart`, `setup_assistant_screen.dart`, `subscription_confirmation_screen.dart`, `app_theme.dart` | Correcto |
| `windowLayoutInDisplayCutoutMode="always"` en API >= 30 claro y oscuro | `android/app/src/main/res/values-v30/styles.xml` y `values-night-v30/styles.xml` | Correcto |
| Sin atributos obsoletos en estilos propios (`statusBarColor`, `navigationBarColor`, `windowTranslucent*`, `windowOptOutEdgeToEdgeEnforcement`, `shortEdges`) | `res/values*/styles.xml` | Verificado por `test/edge_to_edge_and_insets_test.dart` |
| Sin `setStatusBarColor`, `setNavigationBarColor`, `setSystemUiVisibility` ni `SYSTEM_UI_FLAG` en código propio | `MainActivity.kt` (solo aparecen en comentarios explicativos) y resto de `lib/` | Verificado con búsqueda y prueba |
| Manifiesto propio sin `windowOptOutEdgeToEdgeEnforcement`, `fitsSystemWindows`, `windowTranslucentStatus` ni `windowTranslucentNavigation` | `android/app/src/main/AndroidManifest.xml` | Verificado con prueba |

### Insets revisados (sin huecos detectados)

- **Dock flotante**: `lib/widgets/floating_dock.dart` usa
  `MediaQuery.of(context).padding.bottom` para su margen inferior y
  `FloatingDock.clearance(context)` reserva espacio en listas desplazables.
- **Paywall**: `bottomNavigationBar: SafeArea(...)` en `paywall_screen.dart`
  línea 345 y cuerpo dentro de `SafeArea` (línea 412).
- **Gastos**: barra inferior fija con `SafeArea` (`expenses_screen.dart` línea
  3149), hojas modales con `SafeArea` (línea 735).
- **Hojas modales**: `child_form_sheet.dart`, `biff_review_sheet.dart`,
  `expediente_widgets.dart`, `profile_screen.dart` usan `useSafeArea: true` o
  `SafeArea`; `quick_actions_sheet.dart`, `family_alert_card.dart`,
  `expense_receipt_actions.dart`, `p2p_chat_screen.dart`, `settings_screen.dart`
  y `expenses_screen.dart` envuelven el contenido en `SafeArea`;
  `_CreatePostSheet` de `diary_screen.dart` suma `viewInsets.bottom +
  padding.bottom`; `calendar_export_bottom_sheet.dart` suma
  `padding.bottom + 24`; `tasks_screen.dart` y `medical_record_screen.dart`
  suman el inset inferior.
- **Diario / Calendario / Tareas / Escuela / Historial / Festivos / Bóveda /
  Legal / Perfil / Actividad**: suman `MediaQuery.padding.bottom` o
  `FloatingDock.clearance(context)` en sus listas y FAB.
- **Onboarding / Login / Registro / Splash / Setup / Confirmación de
  suscripción / Demo**: `SafeArea` o `AnnotatedRegion` presentes.

Conclusión: no se encontró ningún atributo obsoleto propio ni un CTA fijo u hoja
sin insets que corregir, por lo que **no se cambió código de UI ni de tema** en
esta tarea (solo se amplió la prueba de regresión).

## 4. Origen real de las advertencias (externo al código propio)

- **Motor Flutter 3.47.0** (incluido en el APK/AAB): `PlatformPlugin` y
  `FlutterFragmentActivity` siguen llamando a `setStatusBarColor`,
  `setNavigationBarColor`, `setNavigationBarDividerColor`,
  `setSystemUiVisibility` y `setSystemUiContrastEnforced`, protegidos por
  guardas de versión (`SDK_INT < 35`, `SDK_INT >= 29`). Es conocido en Flutter
  (`flutter/flutter#169810`, `#175262`, `#183372`) y el análisis estático de
  Play lo marca aunque en Android 15/16 no se ejecute por las guardas.
- **AndroidX** (`androidx.activity:activity-ktx:1.12.4`,
  `androidx.core:core-ktx:1.18.0`): `EdgeToEdgeApi23/26/29/35` con despacho por
  versión y `WindowInsetsControllerCompat`.
- **Actividades de terceros en el manifiesto fusionado** que no llaman a
  `enableEdgeToEdge()` y/o declaran `fitsSystemWindows="true"` en sus propias
  actividades:
  - `androidx.credentials...HiddenActivity` y
    `IdentityCredentialApiHiddenActivity` (`fitsSystemWindows="true"`,
    `Theme.Hidden`, `androidx.credentials:credentials-play-services-auth:1.6.0`).
  - `com.revenuecat.purchases.amazon.purchasing.ProxyAmazonBillingActivity` y
    `SimulatedStoreErrorDialogActivity` (`purchases_flutter` /
    `purchases-store-amazon:9.29.0`).
  - `io.flutter.plugins.urllauncher.WebViewActivity`,
    `com.android.billingclient.api.ProxyBillingActivity(V2)`,
    `com.google.android.gms...SignInHubActivity`, `GoogleApiActivity`,
    `PlayCoreDialogWrapperActivity`.

No se tocaron estas dependencias ni se ocultaron actividades: hacerlo
implicaría modificar el motor/plugins o el comportamiento de login, compras o
enlaces, con riesgo de regresión y sin eliminar necesariamente el aviso.

## 5. Qué se decidió NO hacer (y por qué)

- **No** quitar `statusBarColor`/`systemNavigationBarColor` de
  `AppTheme.systemOverlayStyle`: en Android <= 14 siguen siendo necesarios para
  la transparencia; en Android 15+ Flutter 3.47 ya los ignora mediante
  `SDK_INT < 35`. Quitarlos degradaría versiones anteriores.
- **No** añadir `windowOptOutEdgeToEdgeEnforcement`: en targetSdk 36 no permite
  salir del modo borde a borde y es justamente un parámetro obsoleto para Play.
- **No** cambiar `FlutterFragmentActivity` a `FlutterActivity`: `local_auth` y
  otros plugins requieren `FragmentActivity`; el `setSystemUiVisibility(0x500)`
  de `FlutterFragmentActivity` es interno del motor.
- **No** recolorear, ni tocar `values-v30` más allá de lo ya existente, ni
  agregar `fitsSystemWindows` en vistas propias.

## 6. Pendiente para Cesar / verificación en dispositivo Android 16

1. **Decisión**: aceptar las 2 advertencias como informativas mientras se
   mantenga Flutter 3.47 y las dependencias actuales, o planear actualización de
   Flutter/plugins cuando exista versión que deje de usar estas APIs. No es
   bloqueante para publicar.
2. **Verificar en un dispositivo real con Android 16** (no se instaló en A55 ni
   en otro equipo en esta tarea):
   - Barras de estado y navegación transparentes en modo claro y oscuro, con
     iconos legibles y sin banda de contraste.
   - Navegación por gestos y por 3 botones: el dock flotante, el CTA fijo del
     paywall, las hojas modales (registro de gasto, hijo, perfil, acciones
     rápidas) y las listas no quedan bajo la barra inferior.
   - Con teclado abierto en hojas y formularios, los campos y el CTA siguen
     visibles (`viewInsets`).
   - En pantallas con recorte de cámara (cutout), el contenido no queda tapado.
   - `logcat` sin errores de `EdgeToEdge`/insets.
3. **Siguiente subida a Play Console**: revisar si las advertencias persisten en
   el nuevo bundle; si persisten, adjuntar este análisis al seguimiento.

## 7. Pruebas

- `test/edge_to_edge_and_insets_test.dart` ampliado para comprobar que
  `MainActivity.kt` (sin comentarios) no usa APIs obsoletas y que
  `AndroidManifest.xml` propio no contiene atributos obsoletos de borde a borde.
- El resto de la cobertura de barras, `AnnotatedRegion`, insets y configuración
  nativa se mantiene igual.
