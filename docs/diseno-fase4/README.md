# Diseño Fase 4 — Lo mejor de cada diseño, aplicado por pantalla

Fecha: 2026-12-02 · Rama: `main` · Dispositivo: Samsung Galaxy A55 (`RZCXB1WK7MR`, USB, sesión `reviewer@coparentingmx.test`, familia de Mateo y Sofía, co-padre Google, saldo `$1,275`).

## Principios de coherencia visual
- **Un solo sistema visual**: se mantiene intacta la paleta de producción (`#1D4ED8` / `#3B82F6`), el tema crema/océano (`AppTheme` / `AppPalettes`), la escala tipográfica (`AppTypography`, mínimo `12 sp`), los radios (`AppRadius`) y la barra flotante pill con botón central (`FloatingDock`).
- **Inicio Fase 3 respetado**: se conserva el orden por urgencia y la sección `'Requiere tu atención'`; únicamente se refinan detalles aditivos de composición en `HomePriorityCard` y `HomeBalanceCard`.
- **Fuentes de referencia**: los 22 diseños del tablero (`coparenting-diseno-visual-referencias.md`: 18 shots de Dribbble + 4 casos web) y el marco revisado de UX Pilot (`referencia-inicio-uxpilot.md`).

---

## Paso 1 — Tabla de mapeo del tablero visual (22 diseños → pantalla)

| # | Diseño / Fuente | Rasgo visual más fuerte | Pantalla / Sección destino | Qué aporta concretamente en Fase 4 |
| :--- | :--- | :--- | :--- | :--- |
| 1 | **Venn: Co-parenting App** (Migambi Global, Dribbble) | Calendario por hogar con entregas, cuenta atrás, detector de tono en azul afín | **Inicio**, **Calendario** y **Mensajes** | Mini-franja semanal + píldora de cuenta atrás en `HomePriorityCard`; icono de entrega en celdas de calendario; indicador `"Tono BIFF activo"` en Mensajes. |
| 2 | **Co-Parenting & Family Management** (Asib Iquebal, Dribbble) | Dashboard de 4 módulos con custodia vigente, próximo intercambio y conteo de pendientes | **Inicio** | Base estructural de Fase 3 reforzada con cuenta regresiva explícita junto a la próxima entrega (`Hoy`, `Mañana`, `En X días`). |
| 3 | **Kiido** (ALTA Studio, Dribbble) | Tarjetas con estado seleccionado claro, icono identificador y jerarquía de opciones | **Paywall** | Tarjetas de plan (`Plus IA`, `Esencial`) con icono de plan en chip `36×36`, tinte sutil al seleccionar y badge de ahorro anual. |
| 4 | **Both Homes** (Phenomenon Studio, Dribbble) | Tira semanal codificada por color por progenitor, filtros por hijo y bandas claras | **Calendario (Semana y Mes)** | `WeekStrip` con nombre real del co-padre (ej. `Goo`) y micro-marcador de día de intercambio. |
| 5 | **The Family Space** (Jan Stanislavovič, Dribbble) | Sobriedad editorial y calma visual frente a colores estridentes | **Paywall** y **Encabezados** | Jerarquía serena en el Paywall sin saturación comercial ni gradientes agresivos. |
| 6 | **Parenting & Child Custody Part 2** (Liviu Ang, Dribbble) | Porcentajes de custodia destacados en dashboard mensual junto a módulos familiares | **Calendario (`OvernightSummaryCard`)** | Dos bloques KPI claros con porcentaje grande en `JetBrains Mono` (`50%`) y conteo de noches por hogar. |
| 7 | **Baby Buddy — dark theme** (Igor Plac, Dribbble) | Expediente de salud infantil con lectura nítida y contraste cuidado en oscuro | **Expediente Médico** | Limpieza de grises fijos por tokens del tema y cabecera `"Información Vital"` con avatar del hijo. |
| 8 | **Parenting App** (Musemind, Dribbble) | Perfiles de hijos, hitos y diario cálido con paleta azul cercana | **Diario** e **Inicio (`Mis hijos`)** | Avatares coherentes en tarjetas de recuerdos del Diario (sin rojo de error para recuerdos propios). |
| 9 | **Shared Family Calendar Concept** (Heyo, Dribbble) | Detección visual de solapamientos/conflictos al fusionar agendas | **Calendario (Día seleccionado)** | Alerta discreta de posible empalme de horario o día de entrega con múltiples actividades. |
| 10 | **Blinkap — Shared Expenses** (Shahzaib K., Dribbble) | Balance neto protagonista (`Te deben / Debes`), "Settle Up" directo y filas escaneables | **Gastos (Resumen y Lista)** | Píldora de estado en tarjeta hero, nombres reales en sub-tarjetas y filas con badge de categoría, reparto (`50/50`) y estado de recibo. |
| 11 | **Mobile Chat UI** (Ronas IT, Dribbble) | Lista de conversaciones limpia con avatar, hora y burbujas modernas | **Mensajes** y **Chat Familiar** | `FamilyAvatar` en la lista y en el `AppBar` del chat, contador real de no leídos y ticks discretos de envío/registro en burbujas. |
| 12 | **KidsPay** (Mahima Mahajan, Dribbble) | Jerarquía numérica nítida y barra de progreso visual compacta | **Gastos** e **Inicio (`HomeBalanceCard`)** | Barra horizontal proporcional de reparto/balance (`Tú` vs co-padre) con marca central de referencia. |
| 13 | **Parents for children in divorced families** (Janika Mandel, Dribbble) | Ilustración empática de dos hogares en gama azul | **Calendario** y **Onboarding** | Base cromática e ilustrativa de dos hogares ya integrada en Fase 2 (`customTwoHomes`, `customHandover`). |
| 14 | **Family Illustration Set** (Prosymbols, Dribbble) | Ilustraciones lineales limpias de familia | **Onboarding** y **Estados vacíos** | Referente de línea limpia complementaria en escenas vacías y bienvenida. |
| 15 | **Child & Parenting Icon Set** (Linseed Studio, Dribbble) | Iconografía plana temática de crianza | **Expediente Médico** y **Diario** | Consolidado junto con `AppCustomIcon` e iconos Phosphor temáticos en salud y gastos. |
| 16 | **Health App Onboarding** (QClay, Dribbble) | Flujo guiado con ilustración y pregunta inicial antes del CTA | **Onboarding / Asistente** | Ya cubierto en `OnboardingScreen` + `SetupAssistantScreen`; preservado sin regresión. |
| 17 | **Empty state placeholders — Dark mode** (Virgil Pana, Dribbble) | Placeholders con marco sutil que integran bien la ilustración en modo oscuro | **Estados vacíos globales** | Marco suave con fondo `surfaceElevatedDark` / `primarySoftLight` y borde fino en `AppEmptyState` y `EmptyStateCard`. |
| 18 | **Notification, Group & Messages Empty States** (Masood Ali, Dribbble) | Jerarquía corta: ilustración + frase cálida + CTA contextual | **Mensajes** | En bandeja vacía con co-padre vinculado, CTA directo `'Escribir primer mensaje'` hacia Chat Familiar. |
| 19 | **Kids Connect** (Nuray Betul, web) | Sistema coherente de avatares familiares en home y detalle de hijos | **Inicio (`HomePriorityCard`)** | Avatares superpuestos de Mateo y Sofía en la esquina de la tarjeta hero de custodia. |
| 20 | **Fireart Parents app** (Fireart Studio, web) | Propuesta de valor clara, tarjetas aireadas y chips de confianza | **Paywall** | Píldora `'COMIENZA GRATIS'`, chips de confianza (`1 plan para ambos padres`, `Cancela en Google Play`, `Sin anuncios`) y línea de tiempo iconográfica. |
| 21 | **OurFamilyWizard** (web) | ToneMeter amable y sellos discretos de registro verificable | **Mensajes** y **Chat Familiar** | Sello `"Historial verificable · Tono BIFF"` en AppBar y etiqueta discreta sin tono judicial agresivo. |
| 22 | **Fayr** (web) | Parenting Report visual con porcentajes de custodia y reparto mensual de gastos | **Calendario** y **Gastos** | Reporte visual mensual en `OvernightSummaryCard` y barra comparativa `Tú X% · Co-padre Y%` con marca del `50%` en Gastos. |

---

## Paso 2 — Qué cambió en cada pantalla (Antes vs. Después)

### 1. Inicio (`dashboard_screen.dart`, `widgets/home_cards.dart`)
- **Base Fase 3 preservada**: se mantiene intacto el orden por urgencia (`HomePriorityCard` → `'Requiere tu atención'` → `HomeBalanceCard` + `HomeMetricsRow` → `'Mis hijos'` → `'Plan de hoy'` → Módulos y Accesos rápidos) y la barra flotante pill.
- **`HomePriorityCard`**: agrega hasta 2 `FamilyAvatar` superpuestos de los hijos (Mateo y Sofía), píldora compacta de cuenta regresiva junto a la próxima entrega (`Hoy`, `Mañana`, `En X días`) y una mini-franja semanal de 7 días (`L M M J V S D`) calculada con `CustodyResolver`, con iniciales reales (`T` / `G`), anillo en hoy y micro-icono de entrega (`⇄`).
- **`HomeBalanceCard`**: incorpora una barra horizontal proporcional (`palette.primary` / `palette.coral`) cuando hay saldo pendiente entre los progenitores.

### 2. Calendario (`calendar_screen.dart`, `widgets/custody_month_grid.dart`, `widgets/week_strip.dart`)
- **`CustodyMonthGrid` y `CustodyLegend`**: agrega indicador de día de entrega (`⇄`) en la fila inferior de indicadores (sin colisionar con el número del día) y su entrada correspondiente en la leyenda.
- **`OvernightSummaryCard`**: diseño tipo reporte mensual con tarjetas KPI por progenitor (`Noches contigo` / `Noches con <Nombre>`, porcentajes destacados en `JetBrains Mono`) adaptativo a columna en escala de texto `> 1.25`, más marca central de `50%` en la barra proporcional.
- **`WeekStrip`**: muestra el nombre corto real del co-padre (ej. `Goo`) e icono de entrega.
- **`CalendarScreen`**: acciones secundarias uniformadas como píldoras de utilidad (`_utilityPill`), detección discreta de empalmes/carga en el día seleccionado (`_dayOverlapNotice`) y limpieza de colores hex literales en el banner de sincronización.

### 3. Gastos (`expenses_screen.dart`)
- **Nombres reales**: obtiene miembros de familia (`fetchMembers`) para mostrar `'Google te debe'`, `'Le debes a Google'` y `'<Nombre> pagó'` en balance, dona y lista.
- **Tarjeta hero y gráfica**: píldora de estado (`'Al corriente'`, `'Saldo a tu favor'`, `'Por liquidar'`) junto a `ESTADO DE CUENTA`, y barra horizontal comparativa `Tú X% · <Nombre> Y%` con marca central del `50%` sobre `SplitDonut`.
- **Filas escaneables**: reemplaza el punto `10×10` por un badge `40×40` con icono temático por categoría (`colegiatura`, `salud`, `alimentacion`, `ropa`, `transporte`, `actividades`, `otros`), muestra chip de reparto (`50/50`, `70/30`), etiqueta `'Recibo'` cuando hay comprobante y sustituye hex literales por tokens de `AppTheme`.

### 4. Mensajes y Chat Familiar (`messages_screen.dart`, `p2p_chat_screen.dart`)
- **`MessagesScreen`**: añade chips `"Tono BIFF activo"` e `"Historial verificable"`, avatar vectorial `FamilyAvatar` en `Chat Familiar · <Nombre>`, contador real de no leídos (`fetchChatUnread`) y CTA directo `'Escribir primer mensaje'` en estado vacío cuando ya existe co-padre vinculado.
- **`P2pChatScreen`**: `AppBar` con `FamilyAvatar` + subtítulo `"Historial verificable · Tono BIFF"`, eliminación de detección hardcodeada `'maria'` y hex fijos, chip neutro `'Co-padre'` y ticks de confirmación (`checks`) en burbujas enviadas.

### 5. Paywall (`paywall_screen.dart`)
- **Hero y tarjetas**: píldora `'COMIENZA GRATIS'`, 3 chips de confianza (`'1 plan para ambos padres'`, `'Cancela en Google Play'`, `'Sin anuncios'`), icono de plan `36×36` en cada tarjeta, tinte sutil al seleccionar, badge de ahorro en periodo anual (`Ahorras 37%` / `Ahorras 28%`) y línea de tiempo con nodos circulares iconográficos (`gift`, `bell`, `calendarCheck`) conservando intactos precios, textos y lógica RevenueCat.

### 6. Pulido transversal (`app_empty_state.dart`, `empty_state_card.dart`, `medical_record_screen.dart`, `diary_screen.dart`)
- **Estados vacíos**: marco suave con fondo `surfaceElevatedDark` / `primarySoftLight` y borde fino para integrar ilustraciones en claro y oscuro.
- **Expediente Médico y Diario**: `FamilyAvatar` en cabecera `"Información Vital"`, reemplazo de `Colors.grey.shade600` por token `onSurfaceVariantLight`, y eliminación de rojo `errorColor` en avatar de recuerdos propios del Diario.

---

## Verificación técnica y en Galaxy A55

| Comprobación | Resultado |
| :--- | :--- |
| `flutter analyze` | `0 issues` (`No issues found!`, 11.9 s) |
| `flutter test` | `201/201` en verde (incluye nuevo `test/design_phase4_test.dart` y todas las suites previas) |
| Galaxy A55 (`RZCXB1WK7MR`, USB) claro `0.8` | Verificadas Inicio, Calendario (Mes + Semana), Gastos (Resumen + Lista), Mensajes, Chat Familiar y Paywall; sesión `reviewer@coparentingmx.test` intacta (`Mateo y Sofía`, saldo `$1,275`) |
| Galaxy A55 tema oscuro `0.8` | Verificadas Inicio, Calendario Mes, Gastos Resumen/Lista, Mensajes y Paywall con contraste correcto |
| Galaxy A55 texto grande `font_scale 1.3` | Verificadas Inicio, Calendario Mes, Gastos Resumen/Lista, Mensajes y Paywall: `0` desbordes y `0` `RenderFlex overflowed` / `FlutterError` / `FATAL EXCEPTION` en `logcat` |
| Estado final restaurado en A55 | Inicio al frente, tema claro, `font_scale 0.8`, TalkBack apagado (`null`), sesión reviewer intacta |

---

## Capturas Antes / Después (`docs/diseno-fase4/`)

- **Antes (referencias limpias de Fase 2 / Fase 3):**
  - `antes_01_inicio_claro.png`, `antes_02_calendario_mes.png`, `antes_04_gastos_resumen.png`, `antes_05_gastos_lista.png`, `antes_06_mensajes.png`, `antes_07_chat.png`, `antes_08_paywall.png`.
- **Después (Fase 4 en claro `0.8`, oscuro `0.8` y texto `1.3`):**
  - Inicio: `despues_01_inicio_claro.png`, `despues_01_inicio_claro_scroll.png`, `despues_01_inicio_oscuro.png`, `despues_01_inicio_1_3.png`.
  - Calendario: `despues_02_calendario_mes_claro.png`, `despues_02_calendario_mes_scroll_claro.png`, `despues_02_calendario_mes_oscuro.png`, `despues_02_calendario_mes_1_3.png`, `despues_03_calendario_semana_claro.png`.
  - Gastos: `despues_04_gastos_resumen_claro.png`, `despues_04_gastos_resumen_scroll_claro.png`, `despues_04_gastos_resumen_oscuro.png`, `despues_04_gastos_resumen_1_3.png`, `despues_05_gastos_lista_claro.png`, `despues_05_gastos_lista_oscuro.png`, `despues_05_gastos_lista_1_3.png`.
  - Mensajes y Chat: `despues_06_mensajes_claro.png`, `despues_06_mensajes_oscuro.png`, `despues_06_mensajes_1_3.png`, `despues_07_chat_claro.png`.
  - Paywall: `despues_08_paywall_claro.png`, `despues_08_paywall_oscuro.png`, `despues_08_paywall_1_3.png`.
  - Estado final del dispositivo: `despues_99_estado_final_a55.png`.
