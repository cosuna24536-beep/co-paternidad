# Fase 8 — Correcciones de gestión de hijos y edición de perfil

**Fecha:** 2026-12-02  
**Alcance:** Correcciones completas P0, P1 y P2 derivadas de [Fase 7](../investigacion-hijos-perfil/README.md), con despliegue del API en producción (`servidor-ubuntu`) y compilación de APK release firmado.  
**Integridad verificada:** Sesión real de Cesar en Galaxy A55 (`RZCXB1WK7MR`) intacta; sus hijas (`Sofia` y `Alina`) y su perfil (`Cesar Osuna`, `photo_url` de Google, `avatar_id` nulo) permanecen intactos sin ediciones ni bajas.

> **Nota de privacidad:** Las capturas en esta carpeta corresponden a la cuenta real de Cesar en producción; se conservan exclusivamente de forma local en `docs/fase8-hijos-perfil/` y no deben compartirse ni publicarse.

---

## Correcciones implementadas

### P0 — Hijos: editar nombre y fecha de nacimiento + expediente correcto
- **API (`apps/api/src/server.ts`)**:
  - `PATCH /families/:familyId/children/:childId` (`requireAuth` + `requireManager`) con validación Zod (`displayName` 1..80, `birthDate` real `YYYY-MM-DD` >= 1990 o `null`) y registro en `audit_entries` (`child.updated`).
  - Validación de fecha real (`isValidBirthDate`) aplicada también a `POST /families/:familyId/children`.
- **Flutter**:
  - `FamilyService.updateChild(childId, displayName, birthDate)` en `apps/mobile-flutter/lib/services/family_service.dart`.
  - Componente unificado [`child_form_sheet.dart`](../../apps/mobile-flutter/lib/widgets/child_form_sheet.dart) (`ChildBirthDateField` con `showDatePicker` nativo, cálculo de edad en vivo, botón para limpiar fecha, y `showChildFormSheet`) integrado en los **7 flujos**:
    1. `DashboardScreen` (`+ Agregar`, menú `⋮` y edición en detalle del hijo)
    2. `SettingsScreen` (`+ Agregar hijo` y hoja de acciones al tocar cada chip de hijo)
    3. `CalendarScreen` (alta rápida de hijo cuando no hay hijos al crear evento)
    4. `MedicalRecordScreen` (estado vacío sin hijos, reemplazando el campo manual `AAAA-MM-DD`)
    5. `SchoolScreen` (estado vacío sin hijos, reemplazando el campo manual `AAAA-MM-DD`)
    6. `FamilySetupScreen` (`ChildBirthDateField`)
    7. `SetupAssistantScreen` (`ChildBirthDateField`)
  - Botón `Editar datos` en la hoja de detalle del hijo (`DashboardScreen._showChildDetailsSheet`) y al tocar cada chip en `Ajustes de Familia` (`SettingsScreen`).
  - `MedicalRecordScreen({this.initialChildId})` ahora recibe el `childId` seleccionado desde `DashboardScreen`, corrigiendo el bug por el que abrir el expediente de `Alina` mostraba a `Sofia`.

### P1 — Hijos: quitar/archivar con desactivación lógica
- **API (`apps/api/src/server.ts`)**:
  - `DELETE /families/:familyId/children/:childId` (`requireAuth` + `requireManager`) realiza desactivación lógica (`UPDATE children SET is_active = false, updated_at = now()`) para respetar las llaves `ON DELETE RESTRICT` de `events`, `expenses` y `agreement_requests`, registrando `writeAudit(..., 'child.deactivated', 'children', childId, { displayName })`.
  - `GET /families/:familyId` filtra `and is_active = true` en `children`.
- **Flutter**:
  - `FamilyService.deleteChild(childId)` enviando `body: const {}` (requisito de `ApiClient` + Fastify).
  - Botón destructivo `Quitar hijo/a` con confirmación explícita (`showDeleteChildConfirmation`) y háptica en la hoja de detalle del hijo y en `Ajustes de Familia`.

### P0 — Perfil: edición de nombre, avatar y foto
- **BD y API**:
  - Migración [`028_user_avatar_id.sql`](../../apps/api/src/migrations/028_user_avatar_id.sql): columna `avatar_id text` en `users`.
  - `GET /me` lee `id, email, display_name, active_family_id, photo_url, avatar_id` frescos desde `users` (ya no depende del JWT viejo).
  - `PATCH /me` actualiza `users` (y `family_members.display_name` en transacción) con validación de `avatarId` (`adult_a`, `adult_b`, `adult_neutral`, `initials`) y `photoUrl` seguro (`https://` o `/avatars/...`), devolviendo `user` y nuevo `token`.
  - `POST /me/photo` (validación por magic bytes JPEG/PNG/WebP hasta 5 MB, almacenamiento en `/data/uploads/avatars/<uuid>.<ext>`), `DELETE /me/photo` (limpieza de disco y BD) y `GET /avatars/:fileName`.
- **Flutter**:
  - `AuthService` (`User.avatarId`, `updateProfile`, `uploadProfilePhoto`, `deleteProfilePhoto`, `hydrateCurrentUser` sincronizado con el servidor) y `ApiClient` (`resolveUrl`, `uploadProfilePhoto`).
  - `ProfileScreen`: botón `Editar perfil` y hoja modal `_EditProfileSheet` con edición de nombre, carga/eliminación de foto (`ImagePicker` galería/cámara) y selector de 4 avatares (`Hombre`, `Mujer`, `Neutro`, `Iniciales`), conservando intacto el desplazamiento `SingleChildScrollView` de Fase 5.

### P2 — Consistencia de avatares entre pantallas
- Nuevo avatar SVG neutro [`adulto_neutro.svg`](../../apps/mobile-flutter/assets/illustrations/avatars/adulto_neutro.svg) y soporte en [`family_avatar.dart`](../../apps/mobile-flutter/lib/widgets/family_avatar.dart) (`FamilyAvatarVariant.adultNeutral`, `fromId`, `resolveAdult`, `avatarId`, `initials`).
- `GET /families/:familyId` hace `LEFT JOIN users u on u.id = fm.user_id` para devolver `photoUrl` y `avatarId` en `members`.
- `SettingsScreen` elimina el desplazamiento por `index` en `FamilyAvatarVariant.forAdult` y muestra foto real / `avatarId`.
- `MessagesScreen` y `P2pChatScreen` reemplazan `FamilyAvatarVariant.adultB` hardcodeado por los datos reales del co-padre (vía `otherParentMember` en `home_summary.dart`).
- `DashboardScreen` y `DiaryScreen` pasan `avatarId` y `displayName` a `FamilyAvatar`.

---

## Verificación ejecutada

### Pruebas automatizadas y compilación
- **API (`apps/api`)**:
  - `npm run typecheck` (`tsc --noEmit`): 0 errores.
  - `npm run build` (`tsc`): compilación limpia en `dist/`.
  - `npx vitest run test/children-and-profile.test.ts test/private-expense.test.ts test/custody-logic.test.ts test/swap-expiry.test.ts`: **4/4 archivos, 35/35 pruebas en verde**. (Nota: las suites `*.audit.test.ts` requieren Postgres local en `:5433` y no se ejecutaron).
- **Flutter (`apps/mobile-flutter`)**:
  - `flutter analyze`: **0 issues** (`No issues found!`).
  - `flutter test`: **207/207 pruebas en verde** (incluye `test/phase8_children_profile_test.dart`, `test/profile_phase5_test.dart` y `test/design_phase2_test.dart`).
  - `flutter build apk --release`: compilado correctamente en `apps/mobile-flutter/build/app/outputs/flutter-apk/app-release.apk` (`84.8 MB`). No se compiló AAB ni se subió nada a Play Console.

### Deploy del API en `servidor-ubuntu`
- **Respaldo previo**: `servidor-ubuntu:~/coparenting/backups_manual/pre_deploy_fase8_hijos_perfil_20261202_130652.sql.gz` (`27K`, `gzip -t` OK).
- **Migración**: `028_user_avatar_id.sql` aplicada sola vía `psql -v ON_ERROR_STOP=1 -1` y registrada en `_schema_migrations`; columna `avatar_id` verificada en `users`.
- **Respaldos previos de artefactos**: imagen `deploy-api:pre-fase8-hijos-perfil-20261202` y directorio `~/coparenting/api/dist.bak-pre-fase8-hijos-perfil-20261202`.
- **Estado del contenedor**: `coparenting-api` reconstruido (`docker compose build api`), `running`, `healthy`, `restarts=0`, conectado a `caddy_proxy` y `deploy_coparenting_internal`, `/data/uploads/avatars` escribible por `node`.
- **Pruebas HTTP y E2E en producción**:
  - `/health` 200 local (`127.0.0.1:8080`) y público vía Caddy (`https://coparenting-api.caalisolutions.com/health`).
  - `PATCH /me`, `POST /me/photo`, `DELETE /me/photo`, `PATCH /families/:id/children/:id` y `DELETE /families/:id/children/:id` devolvieron `401` sin token.
  - Prueba E2E real con la cuenta de revisión `Mariana` (familia `8a7e1840-0188-44a3-89fb-945ca69f0e33`): `GET /me`, alta de `Prueba` (`2021-06-15`), `PATCH` a `Prueba Editado` (`2020-05-10`), `DELETE` soft-delete (`is_active = false`, auditorías `child.created`/`child.updated`/`child.deactivated` verificadas en PostgreSQL, exclusión en `GET /families`), `PATCH /me` + `GET /me` fresco, `POST /me/photo` + `GET /avatars/<uuid>.png` (`200 image/png`), `DELETE /me/photo` (archivo eliminado del disco y `404` local en `127.0.0.1:8080`) y restauración limpia de `Mariana`.
  - 0 errores 500 en `docker logs coparenting-api`.

### Verificación en Galaxy A55 (`RZCXB1WK7MR`) y bloqueo de firma
- **Bloqueo encontrado al intentar `adb install -r`**: la app instalada en el A55 es `1.2.5 (versionCode=59)` descargada desde Google Play Store (`installerPackageName=com.android.vending`), firmada con **Google Play App Signing** (`SHA-256: 62:19:C7:...`), cuya firma difiere de la llave de subida local con la que se firma `app-release.apk`. Android rechazó `adb install -r` con `INSTALL_FAILED_UPDATE_INCOMPATIBLE`.
- En estricto cumplimiento de las reglas de seguridad (`NUNCA desinstales la app del A55`, `NUNCA cierres su sesión`), **no se desinstaló** la app ni se alteró la sesión real de Cesar.
- **Verificación de solo lectura en el A55**:
  - [`01_a55_inicio_intacto.png`](./01_a55_inicio_intacto.png): sesión real de Cesar intacta (`Sofia`, `Alina`, foto de Google arriba a la derecha).
  - [`02_a55_ajustes_foto_google.png`](./02_a55_ajustes_foto_google.png): en `Ajustes de Familia > Miembros en este espacio`, **ya aparece la foto real de Google de Cesar Osuna** en lugar del avatar femenino `adulto_b.svg` gracias al `LEFT JOIN users` desplegado en el API.

---

## Pendientes de decisión de Cesar
1. **Cómo instalar y verificar la UI nueva de Flutter**: la actualización local por `adb install -r` está bloqueada porque el A55 tiene la versión de Google Play Store (firma de Play App Signing). Opciones: (a) publicar una nueva versión (v1.2.6) en Play Console (p. ej. prueba interna o producción cuando Cesar autorice), (b) probar el APK release local en otro teléfono/emulador con cuenta de pruebas, o (c) autorizar desinstalar/reinstalar en el A55 (implica volver a iniciar sesión con Google).
2. **Avatar/foto en `Mi Perfil > Editar perfil`**: Cesar elegirá si conserva su foto de Google o prefiere uno de los avatares/iniciales cuando tenga la nueva versión instalada.
3. **Fecha de nacimiento de Alina**: permanece sin registrar hasta que Cesar la capture en la app.
