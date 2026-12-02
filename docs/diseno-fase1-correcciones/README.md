# Correcciones de la revisión de la Fase 1 de diseño — CoParenting MX

Fecha: 2026-12-02 · Rama: `main` (base `f6c9186`) · Dispositivo: Samsung Galaxy A55 (`192.168.1.64:5555`, Wi-Fi ADB, sesión `reviewer@coparentingmx.test`, tema claro).

## 1. Veredicto por punto

### 1) Gasto privado se registra como compartido
- **Causa raíz**:
  1. En la app (`apps/mobile-flutter`), `expenseOtherShare`, `expenseBreakdownLine` y `expenseCounts` (`lib/models/expense_logic.dart`) no excluían `expenseIsPrivate(e)`, por lo que la lista calculaba `"Te deben $X"` sobre gastos privados, `deriveAlerts` generaba alertas de falta de comprobante/adeudo, `PdfReportService` los incluía en reportes y `expenses_screen.dart` disparaba la notificación local `showExpenseNotification` sin revisar `d.isPrivate`, además de no ocultarlos en filtros/pestañas de pendientes o liquidados ni en la dona de categorías.
  2. En la API (`apps/api/src/server.ts`), la creación (`POST /expenses`), listado (`GET /core/expenses`) y cálculo de balance (`GET /core/expenses/balance`) ya filtraban `is_private`, pero faltaban guardas en rutas secundarias: adjuntar comprobante (`POST /expenses/:id/evidence`), revisar (`POST /expenses/:id/review`), solicitar comprobante (`POST /expenses/:id/request-receipt`), liquidar individual (`POST /expenses/:id/settle`) y masivo (`POST /expenses/settle-all`), reportes (`/reports/expenses`, `/reports/dossier`), archivos (`/files`, `/files/:fileId/download`) y bitácora (`/activity`).
- **Qué se corrigió**:
  - **Flutter** (`expense_logic.dart`, `expense_form_screen.dart`, `expenses_screen.dart`, `pdf_report_service.dart`):
    - `expenseCounts` y `expenseOtherShare` devuelven `false`/`0` para gastos privados; `expenseBreakdownLine` devuelve `"Privado · no entra al balance"`.
    - `deriveAlerts` excluye gastos privados al inicio (sin alertas de adeudo ni comprobante faltante).
    - `expenses_screen.dart`: no muestra notificación local ni mensaje de balance cuando `d.isPrivate == true` (`"Gasto privado registrado. Solo tú lo ves."`); el badge muestra `"Privado"`, el detalle muestra `"Visibilidad: Privado, solo tú"` y `"Estado: Privado"`, la dona por categoría usa `expenseCounts`, Liquidaciones excluye privados y `_visibleExpenses` solo los muestra en la pestaña `Todos` sin filtro de estado.
    - `expense_form_screen.dart`: el resumen del paso 4 indica `"Privado: sin reparto"`.
    - `pdf_report_service.dart`: excluye gastos privados antes de armar el PDF.
  - **API local** (`apps/api/src/server.ts`, sin desplegar a producción):
    - Bloqueado acceso/mutación del otro progenitor a gastos privados ajenos y sus comprobantes/auditoría (`isForeignPrivate`, `notForeignPrivateReceipt`) en `/evidence`, `/review`, `/request-receipt`, `/settle`, `/settle-all`, `/reports/expenses`, `/reports/dossier`, `/files`, `/files/:fileId/download` y `/activity`.
    - Bloqueado `POST /expenses/:id/settle` sobre gastos privados del propio dueño (`400 Bad Request`).
- **Cómo se verificó en el A55**:
  - Se creó el gasto privado `Prueba_privado_f1` por `$1.00 MXN` con comprobante temporal y el interruptor `Gasto privado` activado (`Privado: sin reparto`).
  - Confirmado en vivo: mensaje `"Gasto privado registrado. Solo tú lo ves."`, cero notificaciones locales nuevas en `dumpsys notification`, tarjeta en lista con `"Privado · no entra al balance"` y badge `"Privado"`, detalle con `"Visibilidad: Privado, solo tú"` y `"Estado: Privado"`, balance compartido intacto en `$1,275` (`$5,800` de aporte total).
  - Borrado lógicamente desde la app (`Borrar` -> confirmación -> `"Gasto borrado."`), volviendo exactamente a `5 de 5 gastos`.

### 2) Notificación con error de gramática
- **Qué se corrigió** (`apps/mobile-flutter/lib/services/notification_service.dart`):
  - Extraído `expenseNotificationBody(paidBy, description, amount)` que conjuga `'Tú registraste: ...'` vs `'$paidBy registró: ...'`.
  - Extraído `diaryNotificationBody(author, content)` y aplicado en `showDiaryNotification` para conjugar `'Tú compartiste: ...'` vs `'$author compartió: ...'`.
  - Se buscó en todo `apps/mobile-flutter/lib/` y `apps/api/src/` cualquier otra conjugación en tercera persona con `'Tú'` sin encontrar ocurrencias restantes.

### 3) Texto grande (`font_scale 1.3`)
- **Desbordes y truncamientos corregidos**:
  - **Calendario Mes** (`widgets/custody_month_grid.dart`, `screens/calendar_screen.dart`): celdas pasaron de altura fija `56` a `BoxConstraints(minHeight: 56)` con `Column(mainAxisSize: MainAxisSize.min)` y banda `_Band` escalable con `textScalerOf(context)` para no desbordar `1.8 px` ni recortar `"Tú"`/`"Go"`. El encabezado `"Régimen: ..."` y el botón `"Cambiar régimen"` pasaron de `Row`+`Expanded`+`ellipsis` a `Wrap` sin truncamiento.
  - **Tareas** (`screens/tasks_screen.dart`): la barra de filtros (`Todas`, `Pendientes`, `Completadas`) pasó de `Row` (que desbordaba `31 px`) a `Wrap` con `spacing`/`runSpacing` de `8` y chips autoajustables (`Center(widthFactor: 1, heightFactor: 1)`).
  - **Inicio** (`screens/dashboard_screen.dart`, `widgets/home_cards.dart`): cabecera `"Familia"` envuelta en `FittedBox(fit: BoxFit.scaleDown)` sin truncar; tarjetas de métricas `HomeMetricsRow` pasan a diseño vertical con `bigText` (> `1.15`) y hasta 3 líneas para mostrar completos los títulos; tarjetas de hijos escalan su ancho (`165 * scale.clamp(1.0, 1.6)`) para no cortar `"Edad sin registrar"`.
  - **Gastos** (`screens/expenses_screen.dart`): las pestañas `Resumen`, `Lista` y `Liquidaciones` usan `FittedBox(fit: BoxFit.scaleDown)` y menor padding horizontal para evitar truncamiento.
- **Verificación en A55 (`font_scale 1.3`, portrait)**:
  - Verificado en Inicio, Calendario Mes, Gastos (Resumen y Lista) y Tareas con `0` `RenderFlex overflowed` y `0` excepciones Flutter en `logcat`, y sin truncamientos visibles.
  - **Nota menor fuera de portrait**: en una captura accidental en orientación horizontal (landscape), el `NavigationRail` lateral mostró `BOTTOM OVERFLOWED BY 1.5 PX` bajo la etiqueta `"Mensajes"`; en orientación vertical (portrait) todas las pantallas revisadas quedaron sin desbordes.
  - Escala restaurada a `0.8`.

### 4) Accesibilidad
- **Comprobante** (`apps/mobile-flutter/lib/widgets/receipt_hero.dart`):
  - Agregada etiqueta semántica `kReceiptThumbnailLabel` (`'Comprobante del gasto. Toca para ampliar'`) en `Semantics(button: true, image: true, excludeSemantics: true)` y `excludeFromSemantics: true` en la miniatura `Image.network`, además de `semanticLabel: 'Comprobante del gasto ampliado'` en el visor completo.
- **Verificación en árbol de accesibilidad del A55 (`uiautomator dump`)**:
  - En el detalle de `Prueba_privado_f1` con imagen adjunta se confirmó el nodo con `content-desc="Comprobante del gasto. Toca para ampliar"` (observación menor: `uiautomator` reporta `clickable=false` porque el `onTap` está en el `GestureDetector` interno y no en `Semantics(onTap: ...)`, aunque `button: true` e `image: true` están declarados en la semántica de Flutter).
  - En Tareas (estado vacío con ilustración unDraw `AppIllustrations`) se confirmó que las ilustraciones decorativas no aparecen como nodos en el árbol de accesibilidad.
  - Verificadas las etiquetas de navegación, métricas, tarjetas y botones en Inicio, Gastos y Tareas.

## 2. Verificación técnica

| Comprobación | Resultado |
| :--- | :--- |
| `npx tsc --noEmit` (`apps/api`) | 0 errores |
| `npx vitest run test/private-expense.test.ts` (`apps/api`) | 12/12 tests passing |
| `flutter analyze` (`apps/mobile-flutter`) | 0 issues |
| `flutter test` (`apps/mobile-flutter`) | 178/178 tests passing (incluye `private_expense_test.dart` y `large_text_test.dart`) |
| APK debug `android-arm64` en A55 | Instalado (`lastUpdateTime=2026-12-02 02:26:43`) |

## 3. Evidencias en `docs/diseno-fase1-correcciones/`

| Archivo | Contenido |
| :--- | :--- |
| `01_inicio_1_3.png` | Inicio con `font_scale 1.3`: cabecera `Familia`, métricas y balance completos |
| `02_inicio_hijos_1_3.png` | Inicio (scroll inferior) con `font_scale 1.3`: `Edad sin registrar` completo |
| `03_calendario_mes_1_3.png` | Calendario Mes con `font_scale 1.3`: celdas sin overflow ni recorte de `Tú`/`Go`, `Régimen` completo |
| `04_gastos_resumen_1_3.png` | Gastos Resumen con `font_scale 1.3`: pestaña `Liquidaciones` completa |
| `05_gastos_lista_1_3.png` | Gastos Lista con `font_scale 1.3`: chips y tarjetas sin desbordes |
| `06_tareas_1_3.png` | Tareas con `font_scale 1.3`: filtros en `Wrap` sin desborde e ilustración decorativa |
| `07_form_privado_resumen.png` | Paso 4 del formulario con interruptor `Gasto privado` activo (`Privado: sin reparto`) |
| `08_lista_gasto_privado.png` | Lista con `Prueba_privado_f1`: `"Privado · no entra al balance"` y badge `Privado` |
| `09_detalle_gasto_privado.png` | Detalle de `Prueba_privado_f1`: `Visibilidad: Privado, solo tú`, `Estado: Privado` y miniatura `ReceiptHero` |
| `10_tras_borrado_privado.png` | Lista tras borrado lógico desde la app (`5 de 5 gastos`, `"Gasto borrado."`) |

## 4. Estado final del Galaxy A55
App `com.coparentingmx.app` al frente en Inicio, tema claro, `font_scale` en `0.8`, TalkBack apagado (`enabled_accessibility_services = null`), sesión `reviewer@coparentingmx.test` intacta, pestaña de Chrome intacta, sin datos ni archivos de prueba residuales.
