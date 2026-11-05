---
name: play-console-devops
description: Procedimiento estricto y automatizado para incremento de versión, compilación de AAB y publicación en Google Play Console para CoParenting MX.
---

# Google Play Console DevOps & Release Pipeline — CoParenting MX

Esta skill rige el ciclo de preparación, compilación y despliegue de paquetes de producción (`.aab`) para **Google Play Console** bajo las normas inquebrantables del proyecto CoParenting MX.

---

## 1. Reglas Críticas (NO NEGOCIABLES)

- **AUTORIZACIÓN EXPRESA:** NUNCA compilar un paquete release (`.aab`), ni ejecutar `scripts/upload_to_play_console.py` ni `scripts/promote_to_production.py` sin que el usuario lo haya solicitado o confirmado explícitamente en el turno actual.
- **INTEGRIDAD DE CREDENCIALES:** NUNCA modificar ni exponer:
  - `key.properties`
  - `keystore.jks` / `upload-keystore.jks`
  - `google-services.json`
  - Claves de servicio de Google Cloud / Google Play Developer API.

---

## 2. Flujo de Preparación de Release

### Paso 1: Verificación de Código y Dependencias
Antes de compilar, ejecutar siempre:
```powershell
cd apps/mobile-flutter
flutter analyze
```
*Requisito:* Debe reportar **`No issues found!`** (cero errores, cero advertencias no justificadas).

### Paso 2: Incremento de Versión en `pubspec.yaml`
1. Abrir `apps/mobile-flutter/pubspec.yaml`.
2. Localizar `version: X.Y.Z+BUILD`.
3. Incrementar el `versionCode` (BUILD) en +1 respecto a la última versión en Play Console (ej. de `1.1.0+50` a `1.1.1+51`).
4. Si hay nuevas funcionalidades visibles (como Régimen de Custodia), incrementar también el parche o minor en `versionName` (ej. `1.1.1`).
5. Ejecutar `flutter pub get` para sincronizar.

### Paso 3: Compilación del Android App Bundle (AAB)
*(Solo tras autorización explícita del usuario)*
```powershell
cd apps/mobile-flutter
flutter build appbundle --release
```
El archivo de salida se generará en:
`apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`

---

## 3. Estrategia de Despliegue en Google Play

1. **Subida a Track Interno (Recomendado):**
   - Ejecutar el script automatizado con el service account:
     ```powershell
     python scripts/upload_to_play_console.py --track internal
     ```
   - *Objetivo:* Permite verificar que Google Play procese el bundle, confirme la eliminación de advertencias (como SafetyNet) y apruebe el archivo sin impactar a los usuarios de producción.
2. **Monitoreo de Estado:**
   ```powershell
   python scripts/monitor_play_console.py
   ```
3. **Promoción a Producción:**
   *(Solo tras confirmación de que el track interno está saludable)*
   ```powershell
   python scripts/promote_to_production.py --from-track internal
   ```

---

## 4. Registro y Bitácora

Al completar cualquier paso del release:
1. Actualizar `collab/STATE.md` reflejando la versión activa en cada track.
2. Añadir una línea a `collab/LOG.md` con el timestamp y código de versión.
