# Diseño Fase 3 — Rediseño de Inicio en la app real

Fecha: 2026-12-02 · Rama: `main` · Dispositivo: Samsung Galaxy A55 (`RZCXB1WK7MR`, USB, sesión `reviewer@coparentingmx.test`).

> **Nota sobre referencia UX Pilot:** El enlace `https://uxpilot.ai/a/ui-design?page=ESbOGZtVtF5pcrhW6VYg` redirigió a la pantalla de login en el navegador aislado (sin tocar la pestaña de Chrome de Cesar), por lo que se aplicaron íntegros todos los hallazgos revisados del briefing y de `coparenting-diseno-visual-referencias.md` sin recolorear el tema crema/océano ni alterar la barra flotante pill.

## 1. Qué cambió en cada zona de Inicio (Antes vs. Después)

| Zona | Antes (Fase 2) | Después (Fase 3) |
| :--- | :--- | :--- |
| **Encabezado y filtro** | Saludo `Hola, <Nombre>` + `ChildFilterBar` (`Todos / Mateo / Sofía`). | Igual, conservando tema crema/océano y barra flotante sin cambios. |
| **1. Custodia hoy (`HomePriorityCard`)** | Tarjeta prioritaria sin etiqueta de régimen; abajo aparecía un `CustodyBanner` redundante cuando el régimen ya estaba activo. | Integra el chip del régimen activo (`Semana con cada uno`) dentro de `HomePriorityCard` y elimina el banner duplicado. |
| **2. Requiere tu atención (`HomeAttentionSection`)** | Alertas (`FamilyAlertCard`), intercambios (`CustodySwapCard`), banner pendiente y check-in dispersos debajo de los accesos. | Nueva sección unificada arriba por orden de urgencia: propuesta de custodia, cambios de turno (`CustodySwapCard`), gastos por revisar del otro padre, intercambio mañana, pendientes > 7 días, faltantes de comprobante (deduplicados por gasto) y mensajes sin leer. Incluye contador (`3 pendientes` / `Al día`) y expansión `Ver todas (N)`. |
| **3. Balance y métricas (`HomeBalanceCard` + `HomeMetricsRow`)** | Etiquetas genéricas `Te deben` / `Debes` y texto `BALANCE COMPARTIDO` en `11 sp`. | Muestra nombres reales (`Google te debe` / `Le debes a Google`; `'Tú'` / `'Carlos'` en pruebas), diseño en columna por bloque para soportar escala `1.3` sin desbordes y texto mínimo `12 sp`. |
| **4. Mis hijos y alergias (`HomeChildSummaryCard`)** | Tira horizontal al final con altura fija y sin información médica visible en Inicio. | Sección dedicada `'Mis hijos'` en tarjetas verticales claras con `FamilyAvatar` (Hero), edad y alertas de alergias médicas cargadas desde `familyService.fetchMedical(childId)` (`AllergyAlertBadge` con estilo de alerta grave/moderada/leve o `'Sin alergias registradas'`). La hoja Hero también muestra las alergias y usa tokens del tema. |
| **5. Plan de hoy y próximos 7 días (`TodayPlanCard`)** | Custodia mostraba `'Custodia: contigo'`; la tira de 7 días tenía altura fija de `64 px`; además había una tarjeta duplicada de `'Próximo evento'`. | Custodia muestra `'Custodia: Tú'` o nombre real del co-padre, altura adaptativa al `textScaler` en los hitos de 7 días y filtro por hijo aplicado; se retiró la tarjeta redundante de `'Próximo evento'` y `'Estado del hogar'`. |
| **6. Módulos y accesos rápidos** | `HomeSectionsGrid` arriba (entre Balance y Alertas) y `Módulos de Apoyo Familiar` abajo. | Orden por urgencia: `Módulos de Apoyo Familiar` y `Accesos rápidos` (`HomeSectionsGrid` con los 8 atajos, incluido IA) quedan al final tras lo urgente y cotidiano. |

## 2. Hallazgos aplicados

- **Orden por urgencia:** Custodia hoy → Requiere tu atención → Balance y métricas → Mis hijos (alergias) → Plan de hoy y 7 días → Módulos y accesos.
- **Sección `'Requiere tu atención'` + solicitud unificada:** `buildAttentionItems` en `lib/models/home_summary.dart` y `HomeAttentionSection` / `HomeUnifiedRequestCard` en `lib/widgets/home_attention_section.dart`.
- **Contraste secundario y tokens:** Todos los textos secundarios usan `palette.onSurfaceVariant` (`#465363` en Océano, `#64748B` en Producción, `#C8D6E8` en Oscuro) sin colores hex prohibidos (`palette_colors_test.dart` en verde).
- **Mínimo 12 sp:** Verificado estáticamente en `dashboard_screen.dart`, `home_cards.dart`, `home_attention_section.dart` y `home_sections.dart` (`>= 12.0`).
- **Nombres reales `'Tú/<Nombre>'`:** `resolveParentName` y `otherParentFirstName` en `home_summary.dart`.
- **Alergias con estilo de alerta:** `extractChildAllergies`, `AllergyAlertBadge` y `HomeChildSummaryCard`.

## 3. Verificación técnica y en Galaxy A55

| Comprobación | Resultado |
| :--- | :--- |
| `flutter analyze` | `0 issues` |
| `flutter test` | `196/196` en verde (incluye `test/home_redesign_phase3_test.dart` y actualización de `test/audit_hardening_test.dart`) |
| Galaxy A55 (`RZCXB1WK7MR`, USB) claro `0.8` | Verificado en tope, scroll medio, fondo y hoja Hero de Mateo; sesión `reviewer@coparentingmx.test` intacta |
| Galaxy A55 tema oscuro `0.8` | Verificado en tope y scroll medio con contraste correcto |
| Galaxy A55 texto grande `font_scale 1.3` | Verificado en tope y scroll medio: `0` desbordes y `0` `RenderFlex overflowed` / `FlutterError` en `logcat` |
| Estado final del A55 | Inicio al frente, tema claro, `font_scale 0.8`, TalkBack apagado (`null`), sesión reviewer intacta |

## 4. Capturas antes / después (`docs/diseno-fase3-inicio/`)

- **Antes (de Fase 2):** `antes_01_inicio_claro.png`, `antes_02_inicio_hijos_claro.png`, `antes_03_inicio_oscuro.png`, `antes_04_inicio_1_3.png`.
- **Después (Fase 3):** `despues_01_inicio_claro_top.png`, `despues_02_inicio_claro_scroll.png`, `despues_03_inicio_claro_bottom.png`, `despues_04_hijo_hoja_claro.png`, `despues_05_inicio_oscuro_top.png`, `despues_06_inicio_oscuro_scroll.png`, `despues_07_inicio_1_3_top.png`, `despues_08_inicio_1_3_scroll.png`, `despues_09_estado_final_a55.png`.
