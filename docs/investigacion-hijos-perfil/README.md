# Investigación Fase 7 — Gestión de hijos y edición de perfil

**Fecha:** 2026-12-02  
**Alcance:** Solo investigación (sin cambios de código, sin compilación y sin modificaciones a datos reales).  
**Dispositivo y versión:** Samsung Galaxy A55 (`RZCXB1WK7MR` por ADB TLS), APK release `1.2.5+59`, `HEAD` base `65026f1`.  
**Integridad verificada:** Sesión real de Cesar intacta durante y después del recorrido; sus dos hijas registradas (`Sofia` y `Alina`) permanecen intactas sin altas, ediciones ni bajas.

> **Nota de privacidad:** Las capturas en esta carpeta corresponden a una cuenta real en producción; se conservan exclusivamente de forma local en `docs/investigacion-hijos-perfil/` y no deben compartirse ni publicarse.

---

## Resumen ejecutivo

| # | Problema reportado | Qué existe hoy | Causa raíz en código / BD / API | Prioridad sugerida |
|---|--------------------|----------------|---------------------------------|--------------------|
| 1 | No se puede eliminar/quitar un hijo registrado | No hay acción de eliminar ni archivar en ninguna pantalla | Falta `DELETE /families/:familyId/children/:childId` y `GET /families/:familyId` no filtra `is_active = true`; además `events`, `expenses` y `agreement_requests` usan `ON DELETE RESTRICT` | **P1** (ciclo de vida seguro con soft-delete) |
| 2 | No se encuentra dónde registrar la edad de un hijo | Solo se pide al crear la familia/asistente inicial o en estado vacío de Salud/Escuela; tras crear al hijo es imposible agregarla o editarla | `DashboardScreen`, `SettingsScreen` y `CalendarScreen` usan `showTextInputDialog` (solo nombre) y no existe `PATCH /families/:familyId/children/:childId` ni hoja de edición | **P0** (datos familiares básicos y formulario único) |
| 3 | No se puede editar el perfil y aparece un ícono femenino | `Mi Perfil` es 100% de solo lectura; en `Inicio`/`Mi Perfil` muestra la foto de Google (si existe), pero en `Ajustes de Familia` Cesar aparece con avatar femenino (`adulto_b.svg`) | No existe `PATCH /me` ni selector de avatar/foto; `GET /families/:familyId` no hace `JOIN users` para traer `photo_url`; `FamilyAvatarVariant.forAdult` elige hombre/mujer por paridad ASCII del `userId` (y el chat hardcodea `adultB`) | **P0** (edición de perfil + selector de avatar) |

---

## 1. Hijos — Imposibilidad de eliminar o quitar un hijo registrado

### Evidencia en vivo (Galaxy A55)

- **Inicio (`Mis hijos`)**: Muestra las tarjetas de `Sofia` y `Alina` con acceso únicamente a su hoja de detalle y al botón `+ Agregar`.  
  ![Sección Mis hijos en Inicio](./02_inicio_mis_hijos.png)
- **Detalle de hijo (`Alina`)**: Al tocar la tarjeta de `Alina` se abre la hoja inferior con su nombre, `Fecha de nacimiento: No registrada`, `Alergias: sin registros` y solo tres accesos (`Registrar gasto asociado`, `Ficha Médica`, `Agenda y traslados`). No hay botón de editar ni de quitar/eliminar.  
  ![Hoja de detalle de Alina](./03_detalle_hijo_alina.png)
- **Ficha Médica (`MedicalRecordScreen`)**: Tampoco ofrece gestión del perfil del hijo (ni editar ni quitar). *Observación adicional:* al abrir `Ficha Médica` desde la hoja de `Alina`, la pantalla abre mostrando a `Sofia` (el primer hijo en la lista) porque la navegación no pasa el `childId` seleccionado.  
  ![Ficha Médica abierta desde detalle](./04_expediente_medico_alina.png)
- **Ajustes de Familia (`SettingsScreen`)**: En `Hijos registrados (2)` muestra los chips `Sofia` y `Alina` de forma meramente informativa (no son interactivos) junto al botón `+ Agregar hijo`.  
  ![Ajustes de Familia con hijos y miembros](./06_ajustes_familia_hijos.png)

### Evidencia en código (Flutter + API + PostgreSQL)

- **Base de datos (`apps/api/src/migrations/`)**:
  - La tabla `children` (`001_initial.sql:62-71`) **ya cuenta con la columna** `is_active boolean not null default true`.
  - Existen claves foráneas hacia `children(id)` con distintos comportamientos al borrar:
    - `ON DELETE RESTRICT` en `events` (`001_initial.sql:100`), `expenses` (`001_initial.sql:114`) y `agreement_requests` (`001_initial.sql:126`). Un `DELETE` físico en SQL fallaría en cuanto el hijo tenga un evento, gasto o acuerdo asociado.
    - `ON DELETE CASCADE` en `medical_allergies`, `medical_vaccines`, `medical_records` (`004_add_medical.sql:7,19,32`), `school_announcements`, `legal_documents` (`005_add_school_legal.sql:5,20`) y `child_growth_metrics` (`020_add_child_growth_metrics.sql:5`).
    - `ON DELETE SET NULL` en `family_tasks` (`019_add_family_tasks.sql:5`).
- **API (`apps/api/src/server.ts`)**:
  - Solo existe `POST /families/:familyId/children` (`server.ts:792-810`). **No existen** `PATCH /families/:familyId/children/:childId` ni `DELETE /families/:familyId/children/:childId`.
  - `GET /families/:familyId` (`server.ts:704-708`) consulta `select id, display_name, birth_date, avatar_label, is_active from children where family_id = $1 order by created_at asc` **sin filtrar `and is_active = true`**.
- **Servicio Flutter (`apps/mobile-flutter/lib/services/family_service.dart:461-502`)**:
  - Solo implementa `fetchChildren()` y `createChild()`. No existe método de edición ni de baja/archivado.
- **UI Flutter**:
  - `DashboardScreen._showChildDetailsSheet` (`apps/mobile-flutter/lib/screens/dashboard_screen.dart:847-1007`): solo renderiza las 3 `ListTile` de acciones operativas.
  - `SettingsScreen` (`apps/mobile-flutter/lib/screens/settings_screen.dart:1388-1427`): renderiza cada hijo en un `Container` dentro de un `Wrap` sin `InkWell` ni menú contextual.

### Qué se puede hacer hoy

Nada desde la aplicación: una vez registrado un hijo, queda permanente en la familia salvo intervención manual directa en PostgreSQL.

### Corrección propuesta (Prioridad P1)

1. **API (`apps/api/src/server.ts`)**:
   - Agregar `DELETE /families/:familyId/children/:childId` protegido con `requireAuth` + `requireManager` (o `requirePayer` según regla de negocio de custodia compartida).
   - Implementar **desactivación lógica (soft-delete)** (`update children set is_active = false, updated_at = now() where id = $1 and family_id = $2`) en lugar de `DELETE` físico, preservando integridad referencial (`ON DELETE RESTRICT`) y trazabilidad legal/contable. Registrar `writeAudit(pool, familyId, user.id, 'child.deactivated', 'children', childId, { displayName })` siguiendo el patrón de `member.deactivated` (`server.ts:837-859`) y `expense.deleted` (`server.ts:1061`).
   - Devolver además el conteo de registros asociados (gastos/eventos/acuerdos) en un endpoint o respuesta previa de validación si se desea advertir al usuario antes de archivar.
   - Filtrar `and is_active = true` en `GET /families/:familyId` (`server.ts:705-706`) y revisar que los filtros de selector de hijos solo listen activos (manteniendo nombres en gastos/eventos históricos vía `LEFT JOIN children` ya existente).
2. **Flutter (`family_service.dart`, `dashboard_screen.dart`, `settings_screen.dart`)**:
   - Añadir `deleteChild(String childId)` en `FamilyService` enviando `body: const {}` en `DELETE` (requisito conocido de `ApiClient` + Fastify).
   - Agregar botón destructivo `Quitar hijo/a` con diálogo de confirmación explícito (advirtiendo si conserva historial o se oculta de las listas activas) y háptica en `_showChildDetailsSheet` y al tocar el chip del hijo en `SettingsScreen`.

---

## 2. Hijos — Dónde registrar y editar la edad / fecha de nacimiento

### Evidencia en vivo (Galaxy A55)

- En `Inicio` (`02_inicio_mis_hijos.png`), tanto `Sofia` como `Alina` muestran el subtítulo **`Edad sin registrar`**.
- En `Detalle de Alina` (`03_detalle_hijo_alina.png`), aparece **`Fecha de nacimiento: No registrada`**, sin ningún botón para completarla.
- Al pulsar `+ Agregar` junto a `Mis hijos` en `Inicio` se abre el diálogo `Agregar hijo/a` (`dashboard_screen.dart:659-681`), que **únicamente muestra un campo de texto** (`Nombre del hijo/a (ej. Mateo)`), sin selector de fecha ni campo de edad.  
  ![Diálogo Agregar hijo desde Inicio](./05_dialogo_agregar_hijo_inicio.png)

### Mapa completo en código de los 7 puntos de creación de hijos

| Punto de entrada en Flutter | Archivo y función | ¿Pide fecha de nacimiento? | Cuándo es accesible |
|---|---|---|---|
| Creación inicial de familia | `family_setup_screen.dart:127-133, 518-570` (`_handleCreateFamily`) | **Sí** (`showDatePicker` opcional) | Solo al crear el espacio familiar por primera vez |
| Asistente post-registro | `setup_assistant_screen.dart:68-108` (`_pickBirthDate`, `_next`) | **Sí** (`showDatePicker` opcional) | Solo en el onboarding inicial |
| Estado vacío de Salud | `medical_record_screen.dart:2119-2160` (`_promptAddChild`) | **Sí** (campo de texto libre `AAAA-MM-DD`, sin calendario) | Solo cuando la familia tiene **0 hijos** |
| Estado vacío de Escuela | `school_screen.dart:421-475` (`_createChildFromSchool`) | **Sí** (campo de texto libre `AAAA-MM-DD`, sin calendario) | Solo cuando la familia tiene **0 hijos** |
| **Inicio (`+ Agregar` y menú `⋮`)** | `dashboard_screen.dart:659-681` (`_promptAddChild`) | **No** (`showTextInputDialog`, solo nombre) | Flujo principal en todo momento |
| **Ajustes de Familia (`+ Agregar hijo`)** | `settings_screen.dart:75-102` (`_showAddChildDialog`) | **No** (`showTextInputDialog`, solo nombre) | Flujo principal en Ajustes |
| **Calendario (al crear evento sin hijos)** | `calendar_screen.dart:340-356` | **No** (`showTextInputDialog`, solo nombre) | Al crear evento con 0 hijos |

Además:
- La BD (`children.birth_date date`, `001_initial.sql:66`) y la API (`createChildSchema` en `server.ts:4378-4381` y `POST /families/:familyId/children` en `792-810`) **sí soportan `birthDate` (`YYYY-MM-DD`)**, y `DashboardScreen._formatChildSubtitle` (`dashboard_screen.dart:683-705`) ya calcula automáticamente `"X años"` o `"X meses"`.
- No existe en toda la app ninguna pantalla ni endpoint (`PATCH /families/:familyId/children/:childId`) para **agregar o corregir** la fecha de nacimiento después de haber creado al hijo.
- En el flujo `POST /families` (`server.ts:678-686`), `createFamilySchema` (`4369-4373`) acepta `childName` sin `childBirthDate` (aunque `FamilySetupScreen` opta por llamar `createChild` aparte justo después).

### Qué se puede hacer hoy

Solo es posible capturar la fecha de nacimiento durante el alta inicial de familia (`FamilySetupScreen`/`SetupAssistantScreen`) o en el estado vacío de Salud/Escuela (tecleando `AAAA-MM-DD`). Si un hijo fue registrado desde Inicio o Ajustes (o se omitió la fecha al inicio), hoy **no existe forma en la app** de registrar ni modificar su edad.

### Corrección propuesta (Prioridad P0)

1. **API (`apps/api/src/server.ts`)**:
   - Agregar `PATCH /families/:familyId/children/:childId` (`requireAuth` + `requireManager`) con validación Zod para `displayName` y `birthDate` (`YYYY-MM-DD` o `null`), actualizando `updated_at = now()` y registrando `writeAudit(..., 'child.updated', 'children', childId)`.
2. **Flutter (`family_service.dart` + widget reutilizable `ChildFormSheet` / diálogo unificado)**:
   - Extraer un único formulario reutilizable para crear y editar hijos con:
     - `Nombre` (obligatorio).
     - `Fecha de nacimiento (opcional)` usando `showDatePicker` nativo (en lugar de texto libre `AAAA-MM-DD`) con vista previa de la edad calculada (`"X años"`) y botón para limpiar la fecha.
   - Reemplazar los 5 diálogos dispersos (`DashboardScreen`, `SettingsScreen`, `CalendarScreen`, `MedicalRecordScreen`, `SchoolScreen`) por este componente único.
   - Agregar el botón `Editar datos` dentro de la hoja de detalle del hijo (`DashboardScreen._showChildDetailsSheet`) y al tocar cada chip de hijo en `SettingsScreen`, además de pasar `initialChildId` al abrir `MedicalRecordScreen` desde la hoja de un hijo específico.

---

## 3. Perfil — Imposibilidad de editar datos y por qué aparece un ícono femenino

### Evidencia en vivo (Galaxy A55)

- **Cabecera de Inicio (`01_inicio_arriba.png`) y `Mi Perfil` (`07_mi_perfil_arriba.png`)**: En ambas pantallas, Cesar aparece con su **fotografía real de Google** (obtenida automáticamente al autenticarse con Google Sign-In). Sin embargo, en `Mi Perfil` la tarjeta superior (avatar, nombre completo y correo) es **totalmente estática y de solo lectura**: no hay botón `Editar`, ni icono de lápiz/cámara, ni respuesta al toque.  
  ![Inicio con foto de Google arriba a la derecha](./01_inicio_arriba.png)
  ![Mi Perfil parte superior de solo lectura](./07_mi_perfil_arriba.png)
- **Resto de `Mi Perfil` (`08_mi_perfil_abajo.png`)**: Solo contiene `Seguridad y Acceso` (biometría, PIN, cambiar contraseña, dispositivos de confianza, recordatorio de custodia), `Apariencia` (`Claro` / `Oscuro`) y `Cuenta` (aviso de privacidad, términos, soporte, cerrar sesión y eliminar cuenta).  
  ![Mi Perfil parte inferior](./08_mi_perfil_abajo.png)
- **Ajustes de Familia (`06_ajustes_familia_hijos.png`)**: En la sección `Miembros en este espacio`, **Cesar Osuna sí aparece con el avatar vectorial de mujer (`adulto_b.svg`: cabello largo oscuro, flequillo, blusa azul con cuello ámbar y fondo menta)**.

### Los 4 avatares personalizados de Fase 2 y cómo se asignan

Definidos en `apps/mobile-flutter/lib/widgets/family_avatar.dart:6-66` y almacenados en `apps/mobile-flutter/assets/illustrations/avatars/`:

1. `FamilyAvatarVariant.adultA` (`adulto_a.svg`): fondo azul claro `#DBEAFE`, playera azul `#1D4ED8` con cuello blanco, **cabello corto** (rasgo visual masculino).
2. `FamilyAvatarVariant.adultB` (`adulto_b.svg`): fondo menta `#D1FAE5`, blusa azul `#2563EB` con cuello ámbar, **cabello medio/largo detrás de los hombros y flequillo** (rasgo visual femenino).
3. `FamilyAvatarVariant.childBoy` (`nino.svg`): fondo amarillo suave `#FEF3C7`, cabello corto despeinado.
4. `FamilyAvatarVariant.childGirl` (`nina.svg`): fondo durazno `#FFF0EB`, coletas laterales con moños coral `#FF6B4A`.

### Por qué le aparece el ícono femenino (análisis exacto)

1. **Prioridad `photoUrl` vs respaldo SVG (`family_avatar.dart:98-113`)**: `FamilyAvatar` muestra `Image.network(photoUrl)` solo cuando `photoUrl` viene no nulo y no vacío; de lo contrario (o si falla la carga de red), dibuja `variant.assetPath`.
2. **Solo Google Sign-In rellena `photo_url` (`server.ts:544, 562-568, 578`)**: La columna `users.photo_url` (`021_add_user_photo_url.sql`) únicamente se guarda al iniciar sesión con Google (`POST /auth/google`). En cuentas por correo/contraseña es siempre `null`, y no existe endpoint ni UI para subir foto o elegir avatar.
3. **`GET /families/:familyId` omite `photoUrl` (`server.ts:709-713, 4104-4114`)**: Aunque `SettingsScreen` (`settings_screen.dart:1459`) intenta leer `m['photoUrl'] ?? m['photo_url']`, la consulta SQL en el servidor solo lee `family_members` sin hacer `LEFT JOIN users`, y `mapMember` nunca incluye `photoUrl`. Por eso en `Ajustes de Familia` siempre cae al SVG de respaldo incluso cuando el usuario sí tiene foto de Google.
4. **Elección determinística por paridad ASCII (`family_avatar.dart:54-65`)**:
   ```dart
   final hash = clean.codeUnits.fold<int>(0, (acc, c) => acc + c);
   return (hash + index).isEven
       ? FamilyAvatarVariant.adultA
       : FamilyAvatarVariant.adultB;
   ```
   Como la suma de los caracteres de `userId` (`seed`) + `index` (en `SettingsScreen:1471-1475` pasa `index: idx`) da un número **impar** para el usuario de Cesar en posición 0, el sistema le asigna **`adulto_b.svg` (la mujer)** con 50% de probabilidad aleatoria sobre cualquier usuario nuevo sin `photoUrl`.
5. **Otros puntos detectados en código**:
   - **Hardcode en Mensajes y Chat**: `MessagesScreen` (`messages_screen.dart:357-359`) y `P2pChatScreen` (`p2p_chat_screen.dart:511-513`) tienen **hardcodeado** `const FamilyAvatar(variant: FamilyAvatarVariant.adultB)` (siempre mujer para el co-padre, ignorando su foto o género).
   - **Desincronización entre `SettingsScreen` y `ProfileScreen`**: `SettingsScreen:1474` suma `index: idx` al hash, por lo que el mismo usuario puede verse como hombre en una pantalla y como mujer en otra según su orden en `family_members`.
   - **`GET /me` devuelve `displayName` del JWT (`server.ts:603-621`)**: No lee `display_name` fresco de `users`, lo cual deberá actualizarse si se permite editar el nombre.
   - **Heurística de hijos (`family_avatar.dart:35-51`)**: `forChild` deduce niño/niña únicamente si el nombre termina en `'a'` / `'o'` o está en `_girlHints` (en nombres neutros o terminados en consonante/otra vocal podría asignar el sexo equivocado al no existir selector explícito).

### Qué se puede hacer hoy

No es posible editar el nombre visible, cambiar el género/avatar ni subir o quitar una foto de perfil desde la app. Únicamente las cuentas de Google con foto pública muestran dicha foto en Inicio, Mi Perfil y Diario (pero no en Ajustes de Familia ni en Mensajes/Chat).

### Corrección propuesta (Prioridad P0 + P2)

1. **Prioridad P0 — Backend + BD (`PATCH /me` y avatar explícito)**:
   - Migración nueva: añadir `avatar_id text` (nullable) a `users` (y opcionalmente a `children` para no depender solo de heurística del nombre).
   - Crear `PATCH /me` (`requireAuth`) para actualizar `displayName` (en `users` y en `family_members.display_name` del usuario), `avatarId` (enum validado por Zod) y/o limpiar `photoUrl`. Añadir si se requiere carga de foto propia (`POST /users/me/photo` reutilizando validación de imagen/límite de tamaño o URL controlada).
   - Actualizar `GET /me` (`server.ts:603-621`) para leer `display_name, photo_url, avatar_id` directo desde `users`.
2. **Prioridad P0 — Flutter (`ProfileScreen` + `AuthService`)**:
   - Agregar botón `Editar perfil` en la tarjeta superior de `ProfileScreen` con hoja/diálogo para editar `Nombre` y elegir un avatar de una galería ampliada (incluyendo variantes claras masculinas, femeninas y neutras o iniciales, además de foto de galería/cámara o usar/quitar foto de Google).
   - Refrescar `AuthService.currentUser` tras guardar y reflejar el `avatarId` / `photoUrl` en `Inicio`, `Mi Perfil` y `Diario`.
3. **Prioridad P2 — Consistencia de avatares entre miembros y chat**:
   - Actualizar `GET /families/:familyId` (`server.ts:710-712`) con `LEFT JOIN users u on u.id = fm.user_id` para devolver `photoUrl` y `avatarId` en `mapMember`.
   - Eliminar `index` en `FamilyAvatarVariant.forAdult` dentro de `SettingsScreen` y reemplazar el hardcode `FamilyAvatarVariant.adultB` en `MessagesScreen:357` y `P2pChatScreen:511` por los datos reales (`photoUrl` / `avatarId`) del co-padre.

---

## Orden de prioridad recomendado para implementación (CC)

1. **P0 — Edición de perfil y selector de avatar/foto** (`PATCH /me`, `GET /me` fresco, migración `avatar_id`, UI en `ProfileScreen`).
2. **P0 — Edición de hijos y formulario unificado con calendario** (`PATCH /families/:familyId/children/:childId`, componente `ChildFormSheet` con `showDatePicker` en los 7 puntos y botón `Editar` en detalle/ajustes, más pasar `childId` al abrir `MedicalRecordScreen`).
3. **P1 — Quitar/archivar hijo con soft-delete seguro** (`DELETE /families/:familyId/children/:childId` poniendo `is_active = false`, filtro `is_active = true` en `GET /families/:familyId`, botón `Quitar hijo/a` con confirmación y auditoría).
4. **P2 — Consistencia en Ajustes de Familia y Chat** (`LEFT JOIN users` en `GET /families/:familyId`, quitar `adultB` hardcodeado en `MessagesScreen`/`P2pChatScreen` y permitir elegir avatar de hijo).
