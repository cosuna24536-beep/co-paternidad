# CoParenting MX — Especificación Integral de Producto, Diseño UI/UX y Arquitectura Android

> **Versión:** 1.0 · **Enfoque:** Exclusivamente Móvil Android (una sola mano, sin interfaz de escritorio/PC ni chrome de iOS)  
> **Público objetivo:** Padres separados en México con hijos en edad escolar (moneda MXN, tono cálido, neutral y orientado a reducir fricción).

---

## 1. Resumen Ejecutivo y Visión del Producto

**CoParenting MX** es una aplicación móvil diseñada exclusivamente para celulares Android que centraliza la organización diaria entre padres separados en México: calendario de custodia e intercambios, gastos compartidos 50/50 con comprobantes fotográficos, tareas, salud/botiquín de emergencia, escuela, diario de momentos, documentos clave y comunicación respetuosa asistida.

### Principios Rectores de Diseño
1. **Calma emocional y cero fricción:** Lenguaje neutral, claro y constructivo en español de México; evita métricas agresivas o tonos acusatorios.
2. **100% Android Mobile-First (Thumb-Zone):** Todas las acciones frecuentes, filtros, teclados y menús viven al alcance natural del pulgar con una sola mano. Sin dependencias de *hover* de mouse ni patrones de iOS.
3. **Estética "Vidrio Líquido" (Liquid Glass Azul Océano):** Superficies translúcidas con refracción de luz ambiental, reflejos especulares en domo curvo y alto contraste tipográfico (**WCAG 2.2 AA ≥ 4.5:1** en modo claro y **≥ 9:1** en modo oscuro).
4. **Acciones reversibles con confianza:** Las acciones táctiles rápidas (aprobar gasto, aclarar/rechazar, eliminar, posponer tarea, confirmar entrega) ofrecen confirmación inmediata con botón **Deshacer**.
5. **Accesibilidad real:** Soporte completo para tema Claro / Oscuro / Automático, tamaño de texto **Normal / Grande (`112.5%`)**, `prefers-reduced-motion` y `prefers-reduced-transparency`.

---

## 2. Personas y Contexto de Ejemplo (Escenario Base)

- **Usuario actual:** Mariana (Mamá)
- **Co-padre:** Carlos (Papá)
- **Hijos:**
  - **Sofía** (9 años · 4.º de primaria · Primaria Benito Juárez)
  - **Mateo** (6 años · 1.º de primaria · Primaria Benito Juárez)
- **Fecha de referencia del prototipo:** Domingo 22 de noviembre de 2026 (Noviembre 2026: 17 días con Mamá, 13 días con Papá).

---

## 3. Arquitectura de Información y Navegación

### 3.1 Barra de Navegación Inferior Flotante (`BottomNav`)
Cápsula translúcida de vidrio líquido fija en la parte inferior con **4 destinos principales** + **1 botón central flotante `+` (FAB)** con menú radial/vertical de acciones rápidas:

| Posición | Destino | Descripción |
| :--- | :--- | :--- |
| 1 | **Inicio** (`inicio`) | Resumen diario, entrega/recogida de hoy, saldo 50/50, agenda y checklist |
| 2 | **Calendario** (`calendario`) | Custodia mensual/semanal, intercambios y propuestas de cambio |
| Centro | **Botón `+` (FAB)** | Abre menú de acciones rápidas en vidrio líquido |
| 3 | **Gastos** (`gastos`) | Control 50/50 en MXN, comprobantes, abonos parciales y liquidación |
| 4 | **Mensajes** (`mensajes`) | Chat respetuoso con Carlos, selector de tono y borradores + indicador de no leídos |

### 3.2 Menú Rápido del Botón `+` (FAB)
1. **Registrar gasto 50/50** (abre `AddExpenseSheet`)
2. **Proponer cambio de día/horario** (salta a `Calendario` con diálogo de propuesta)
3. **Nueva tarea pendiente** (salta a `Tareas` con foco en captura)
4. **Nuevo recuerdo en Diario** (salta a `Diario` con formulario abierto)
5. **Nuevo mensaje respetuoso** (salta a `Mensajes`)
6. **Emergencia y Botiquín (SOS)** (abre `EmergencyKitSheet` en 1 toque)
7. **Ver más módulos** (abre `MoreMenuSheet`)

### 3.3 Pantallas Secundarias (`MoreMenuSheet`)
Accesibles desde el menú **Más** o accesos directos en **Inicio**, con gesto **Edge-Swipe** desde el borde izquierdo para volver a Inicio:
- **Asistente IA de Coparentalidad** (`ia`)
- **Salud y Pediatría** (`salud`)
- **Escuela y Tareas Escolares** (`escuela`)
- **Documentos Familiares** (`documentos`)
- **Tareas Compartidas** (`tareas`)
- **Diario de Momentos** (`diario`)
- **Reportes Financieros** (`reportes`)

### 3.4 Hojas Inferiores Modales (`Bottom Sheets`)
1. `AddExpenseSheet` — Registro rápido de gasto con cámara y teclado numérico.
2. `SettleModal` — Liquidación total o pago parcial 50/50 con teclado numérico.
3. `EmergencyKitSheet` — Modo Emergencia / Botiquín médico y teléfonos de marcado directo.
4. `WhatsAppShareSheet` — Generador de resumen neutral para WhatsApp (Balance / Semana).
5. `NotificationsSheet` — Centro de avisos y alertas leídas/no leídas.
6. `MoreMenuSheet` — Hub de pantallas secundarias y cambio rápido de tema.
7. `SettingsSheet` — Tema (Auto/Claro/Oscuro), tamaño de texto (Normal/Grande) y reinicio de ayudas.
8. `ToneSelectorSheet` — Asistente de tono calmado y respetuoso para mensajes.
9. `WelcomeOnboarding` — Bienvenida inicial explicando el flujo principal.

---

## 4. Sistema de Diseño UI/UX ("Vidrio Líquido" Azul Océano)

### 4.1 Paleta de Colores (Sin tonos verdes en toda la app)

#### Modo Claro (Base Crema Cálido + Azul Océano)
| Token / Rol | Hex / Valor | Uso principal |
| :--- | :--- | :--- |
| Fondo crema base (`cream`) | `#FFF8F0` / `#E8EFFA` | Lienzo cálido de baja fatiga visual |
| Crema profundo (`creamDeep`) | `#F5EAE0` | Variantes de fondo suave |
| Superficie atenuada (`surfaceMuted`) | `#F7F1E8` | Contenedores internos y bloques secundarios |
| **Azul Océano Primario (`ocean`)** | `#1E3A8A` | Títulos, íconos clave, acentos principales, progreso |
| Azul Océano Hover (`oceanHover`) | `#172E6E` | Estado presionado de acentos |
| Azul Brillante (`oceanBright`) | `#1D4ED8` | Botones primarios, badges activos, swipe aprobar |
| Azul Suave (`oceanSoft`) | `#EBF2FF` | Etiquetas, fondos de estado confirmado |
| Coral de Atención (`coral` / `coralDeep`) | `#FF6B4A` / `#B83B1F` | Emergencias SOS, gastos rechazados/aclaración, foco |
| Ámbar Pendiente (`amber` / `amberDeep`) | `#F59E0B` / `#92400E` | Gastos pendientes, posponer tareas |
| Tinta Primaria (`--theme-text-primary`) | `#0B1526` | Texto principal sobre vidrio líquido (contraste ≥ 4.5:1) |
| Tinta Secundaria (`--theme-text-secondary`) | `#1E2C40` | Subtítulos y metadatos |
| Tinta Atenuada (`--theme-text-muted`) | `#2F3E54` | Etiquetas de soporte |

#### Modo Oscuro (Azul Noche Profundo + Vidrio Zafiro)
| Token / Rol | Hex / Valor | Uso principal |
| :--- | :--- | :--- |
| Lienzo Oscuro (`canvas`) | `#0B1526` | Fondo principal oscuro |
| Contenedor Exterior (`shellOuter`) | `#070E1A` / `#050B16` | Marco exterior |
| Tarjeta Base (`card`) | `#13223D` | Superficie de respaldo oscuro |
| Superficie Atenuada (`surfaceMuted`) | `#192C4D` | Bloques internos en modo oscuro |
| **Acento Azul Claro (`oceanAccent`)** | `#93C5FD` / `#BFDBFE` | Títulos, íconos, bordes activos |
| Botón Primario Oscuro (`oceanButton`) | `#1D4ED8` | Acciones principales |
| Coral Claro (`coralAccent`) | `#FFA28B` | Estados de alerta / aclaración |
| Ámbar Claro (`amberAccent`) | `#FCD34D` | Estados pendientes |
| Tinta Primaria Oscura | `#FFFFFF` | Texto principal (contraste ≥ 9:1) |
| Tinta Secundaria Oscura | `#E2ECFA` / `#C8D9EF` | Texto secundario y metadatos |

### 4.2 Jerarquía Óptica de Vidrio Líquido (4 Niveles + Hero + Fondo Atmosférico)
- **Capa 0 — Campo de Luz Atmosférica:** 5 orbes multicromáticos suaves (océano, cielo, índigo, ámbar, coral) con animación lenta en el fondo para generar refracción real a través de las tarjetas translúcidas.
- **Nivel 1 (`--glass-bg-1`):** Chips, inputs y bloques internos (`rgba(255,255,255,0.26)` claro / `rgba(26,52,98,0.24)` oscuro) con desenfoque y borde especular.
- **Nivel 2 (`--glass-bg-2` / `.ui-card`):** Tarjetas principales con gradiente de domo curvo, reflejo especular superior (`inset 0 1.5px 0`), luz cáustica inferior derecha en azul cielo y borde `24px`.
- **Nivel 3 (`--glass-bg-3` / `.ui-glass-nav`):** Encabezados fijos (*sticky*) y barra de navegación inferior flotante con claridad óptica cristalina.
- **Nivel 4 (`--glass-bg-4` / `.ui-glass-sheet`):** Hojas inferiores modales y menús contextuales con mayor opacidad (`0.60`) para máxima legibilidad sobre el contenido atenuado.
- **Hero Líquido (`.ui-glass-hero`):** Tarjeta destacada de balance 50/50 en degradado azul translúcido con brillo superior especular y texto blanco de alto contraste.

### 4.3 Tipografía
- **Display / Títulos:** `Quicksand` (`--font-display`), `text-wrap: balance`.
- **Cuerpo / UI:** `Nunito` (`--font-sans`).
- **Números financieros:** `.tabular-nums` obligatorio en todos los montos MXN y porcentajes.

| Clase | Tamaño (`rem` / `px`) | Peso | Interlineado | Uso |
| :--- | :--- | :--- | :--- | :--- |
| `.type-display` | `1.75rem` (28px) | 700 | 1.2 | Montos totales MXN, cifras hero |
| `.type-section` | `1.25rem` (20px) | 700 | 1.25 | Títulos de pantalla y secciones |
| `.type-card` | `1.0625rem` (17px) | 600 | 1.3 | Títulos de tarjeta y conceptos |
| `.type-body` | `1rem` (16px) | 400 | 1.5 | Cuerpo de lectura y formularios |
| `.type-body-sm` | `0.875rem` (14px) | 400 | 1.45 | Metadatos, descripciones y botones secundarios |
| `.type-label` | `0.8125rem` (13px) | 600 | 1.3 | Etiquetas, estado y chips |
| `.type-section-label` | `0.75rem` (12px) | 600 | 1.3 | Micro-encabezados en mayúsculas (`tracking: 0.06em`) |

### 4.4 Escala Táctil (WCAG 2.2 / Ley de Fitts) y Espaciado
- **Ritmo espacial:** Múltiplos de **8pt** (`8px / 16px / 24px / 32px`).
- **Alturas estándar de control (`DESIGN_TOKENS.heights`):**
  - **S (`36px`):** Chips de estado y selectores compactos (`rounded-xl`).
  - **M (`48px`):** Estándar táctil principal para botones, inputs, selects y tabs (`rounded-2xl`).
  - **L (`56px`):** Botones hero, tarjetas de acción principal y filas táctiles amplias (`rounded-2xl`).
- **Foco visible:** `outline: 2.5px solid #FF6B4A; outline-offset: 2px`.
- **Reglas base táctiles Android:** `-webkit-tap-highlight-color: transparent`, `overscroll-behavior-y: contain`, `touch-action: manipulation`.

---

## 5. Sistema de Movimiento y Física (`MOTION_TOKENS`)

Implementado con `motion` v12 (`motion/react`) bajo política global `<MotionConfig reducedMotion="user">`.

### 5.1 Duraciones y Curvas
- `micro`: `120ms`
- `screen`: `320ms`
- `shared`: `360ms`
- `reducedFade`: `100ms` (reemplaza resortes, staggers y rebotes cuando `prefers-reduced-motion: reduce` está activo)
- `easeOutSoft`: `[0.16, 1, 0.3, 1]`
- `easeEmphatic`: `[0.22, 1, 0.36, 1]`

### 5.2 Presets de Resortes (2-Keyframe Springs)
| Preset | Stiffness | Damping | Mass | Uso |
| :--- | :--- | :--- | :--- | :--- |
| `soft` | 320 | 28 | 0.90 | Expansión de tarjetas, menús contextuales |
| `fast` | 520 | 30 | 0.72 | Toasts, indicadores rápidos, pull-to-refresh |
| `nav` | 430 | 32 | 0.82 | Píldora activa de navegación y filtros |
| `sheet` | 370 | 34 | 0.85 | Apertura/cierre y snap-points de Bottom Sheets |
| `sharedLayout` | 360 | 32 | 0.88 | Transiciones *shared-element* y reflow `layout` |

### 5.3 Transiciones Clave
- **Expansión orgánica de tarjetas de gasto (`.expenses-list-container`):** Cada tarjeta utiliza la propiedad `layout` dentro de `<LayoutGroup>` para revelar categoría, descripción, motivo del gasto y reparto 50/50 ajustando fluidamente el resto de la lista.
- **Shared-Element Balance Hero:** La tarjeta de balance (`layoutId="balance-card-container"`) conecta visualmente **Inicio**, **Gastos** y el modal de **Liquidación**.
- **Barra de progreso vinculada al scroll:** En la lista de gastos, una barra delgada en azul océano (`#1E3A8A` / `#93C5FD`) refleja el avance de lectura con `useScroll` + `useSpring`.

---

## 6. Experiencia Exclusiva Android Móvil (4 Pilares Táctiles)

### Pilar 1 — Gestos Táctiles Naturales (Una Sola Mano)
1. **Swipe-to-Action en Gastos (`SwipeActionRow`):**
   - **Deslizar a la derecha (≥ 76px o velocidad > 460px/s):** Revela acción líquida azul **Aprobar / Pagado**, confirma el gasto y muestra toast con botón **Deshacer**.
   - **Deslizar a la izquierda (≤ -76px):** Revela acción coral **Aclarar**, abre selector rápido de motivo de aclaración/rechazo con opción **Deshacer**.
   - Protegido con `data-no-swipe="true"` y `touch-action: pan-y` para nunca interferir con el scroll vertical ni con el cambio de pestañas.
2. **Swipe-to-Action en Tareas (`SwipeActionRow`):**
   - **Deslizar a la derecha:** Completar / reabrir tarea inmediatamente.
   - **Deslizar a la izquierda:** Posponer a *"Mañana · Lun 23 nov"* sin abrir menús, con **Deshacer**.
3. **Jalar para actualizar (`PullToRefreshContainer`):**
   - Activo en **Inicio**, **Calendario** y **Gastos**.
   - Umbral de `66px` con amortiguación elástica (`dy^0.84`), indicador flotante de gota de vidrio líquido que rota proporcionalmente al arrastre y confirma actualización.
4. **Swipe horizontal en Calendario:**
   - Deslizar horizontalmente con el pulgar sobre el calendario cambia de **semana** o **mes** según la vista activa (`Mes / Semana`).
5. **Swipe entre pantallas principales y Edge-Swipe atrás:**
   - Deslizar horizontalmente navega entre `Inicio ↔ Calendario ↔ Gastos ↔ Mensajes`.
   - En pantallas secundarias, arrastrar desde el borde izquierdo muestra la píldora de retroceso y regresa a **Inicio**.

### Pilar 2 — Micro-interacciones Físicas y Táctiles
1. **Respuesta Háptica Nativa Android (`triggerAndroidHaptic` vía `navigator.vibrate`):**
   - Desactivada automáticamente si `prefers-reduced-motion: reduce` está activo.
   - Patrones calibrados:
     - `key`: `8ms` (teclado numérico)
     - `tap`: `10ms` (botones, tabs, filtros, cruce de umbral de arrastre)
     - `longPress`: `24ms` (apertura de menú contextual)
     - `refresh`: `[10, 22, 14]` (soltar pull-to-refresh)
     - `confirm`: `[14, 28, 18]` (aprobar gasto, completar tarea, confirmar entrega/recogida)
     - `warning`: `[22, 36, 22]` (aclarar/rechazar, alertas)
2. **Presión Sostenida (`useLongPress` + `LiquidContextMenu`):**
   - Activación a los **480ms** con cancelación automática si el dedo se desplaza > 10px.
   - **En Calendario (sobre cualquier día):** *Proponer cambio de entrega*, *Enviar recordatorio a Carlos*, *Compartir semana por WhatsApp*.
   - **En Gastos (sobre cualquier tarjeta):** *Ver ticket / comprobante*, *Aprobar y marcar pagado*, *Aclarar o rechazar gasto*, *Enviar recordatorio por Mensajes*, *Compartir balance por WhatsApp*.
3. **Brillo Táctil Óptico (`Touch Sheen`):**
   - Listener global pasivo `pointerdown` que calcula coordenadas relativas (`--sheen-x`, `--sheen-y`) sobre `.ui-card`, `.ui-card-interactive` y `.ui-glass-hero`, activando un destello especular radial (`.touch-sheen-active`, `520ms`) exactamente bajo el dedo.

### Pilar 3 — Ergonomía en Zona del Pulgar (Thumb-Zone)
1. **Filtros y búsqueda alcanzables abajo:**
   - **Inicio** y **Tareas:** Barra flotante fija sobre la navegación inferior (`bottom: 86px`) para alternar rápidamente entre **Todos / Sofía / Mateo**.
   - **Gastos:** Barra flotante inferior con resumen de filtros activos y contador de resultados que abre una hoja deslizable con buscador en tiempo real (concepto, categoría o nota), filtro por hijo y filtro por estado.
2. **Teclado numérico integrado en pantalla (`NumericAmountKeypad`):**
   - Presente en **Nuevo gasto** y **Pago parcial** (`SettleModal`).
   - Chips de incremento rápido: **`+$100`**, **`+$500`**, **`+$1,000`**.
   - Matriz 3×4 (`1–9`, `Limpiar`, `0`, `⌫`) con teclas de `48px` y vibración háptica de `8ms` para capturar montos en menos de 5 segundos.
3. **Hojas Inferiores con Arrastre Físico y Puntos de Anclaje (`DraggableBottomSheet`):**
   - Soporte `enableSnapPoints` con anclaje físico entre **Vista media (`70dvh`)** y **Pantalla completa (`93dvh`)**, más botón rápido en la manija (`Pantalla completa ↑` / `Vista media ↓`) y arrastre hacia abajo para cerrar.

### Pilar 4 — Funciones Prácticas de Bolsillo para Coparentalidad
1. **Escaneo rápido de ticket con cámara:**
   - Botón directo en `AddExpenseSheet` usando `<input type="file" accept="image/*" capture="environment" />` para disparar la cámara trasera en Android, previsualizar la foto al instante, eliminarla/retomarla y consultarla ampliada en la hoja de detalle del comprobante.
2. **Tarjeta rápida de "Entrega / Recogida de hoy" (Inicio):**
   - Ubicada en la parte superior de **Inicio** con horario, lugar y botón de 1 toque (**"Ya los recogí / Ya llegué"**). Registra la hora exacta (`es-MX`) con confirmación visual y opción **Deshacer**.
3. **Modo Emergencia / Botiquín (`EmergencyKitSheet`):**
   - Accesible en 1 toque desde el botón **SOS** en el encabezado de **Inicio** o desde el botón `+`.
   - Incluye:
     - **Llamada directa (`tel:`):** Emergencias 911, Pediatra (Dra. Elena Morales), Papá (Carlos) y Primaria Benito Juárez.
     - **Fichas rápidas de Sofía y Mateo:** Tipo de sangre (`O+` / `A+`), alergias destacadas y notas clínicas clave.
     - **Seguro Médico (GNP Gastos Médicos Mayores):** Número de póliza y teléfono de cabina con botón de copia en 1 toque al portapapeles.
4. **Resumen compartible por WhatsApp (`WhatsAppShareSheet`):**
   - Accesible en 1 toque desde **Inicio**, **Calendario** y **Gastos**.
   - Dos plantillas limpias, cálidas y neutrales:
     - **Balance 50/50 mensual:** Total pagado por Mariana, total pagado por Carlos, abonos parciales, saldo neto exacto y lista de gastos pendientes.
     - **Calendario de la semana:** Bloques de custodia de la semana y próximos intercambios con hora, lugar y lista de qué llevar.
   - Acciones en 1 toque: **Abrir en WhatsApp** (`https://wa.me/?text=...`), **Compartir nativo Android** (`navigator.share`) y **Copiar texto**.

---

## 7. Catálogo Detallado de Pantallas

| # | Pantalla | Funciones principales |
| :--- | :--- | :--- |
| 1 | **Inicio** (`HomeScreen`) | Encabezado con SOS, notificaciones y ajustes; Pull-to-Refresh; Tarjeta de Entrega/Recogida de hoy (1 toque); Balance 50/50 compartido + compartir WhatsApp; Próximo intercambio; Checklist de mochila; Agenda de hoy; Accesos rápidos a módulos; Filtro flotante inferior por hijo. |
| 2 | **Calendario** (`CalendarScreen`) | Pull-to-Refresh; Selector **Mes / Semana**; Swipe horizontal para cambiar mes/semana; Código de color Mamá vs. Papá; Detalle de intercambio del día (lugar, hora, artículos a llevar); Flujo de **Proponer cambio** (hora/lugar/motivo); Long-press en fechas para menú rápido; Botón compartir semana en WhatsApp. |
| 3 | **Gastos 50/50** (`ExpensesScreen`) | Pull-to-Refresh; Balance hero 50/50 con desglose porcentual; Botones **Liquidar todo**, **Pago parcial** y **Recordatorio amable**; Lista agrupada por estado y categoría con expansión orgánica `layout`; Swipe derecha (Aprobar) / Swipe izquierda (Aclarar); Long-press menú contextual; Barra flotante inferior de búsqueda y filtros; Hoja expandible de comprobante con foto real del ticket; Historial de liquidaciones. |
| 4 | **Mensajes** (`MessagesScreen`) | Conversación cronológica con Carlos; Indicador de escritura; Selector de tono respetuoso (`ToneSelectorSheet`) para suavizar mensajes; Recepción directa de borradores desde Asistente IA o recordatorios de pago/entrega. |
| 5 | **Asistente IA** (`AiAssistantScreen`) | Respuestas locales contextuales para mediación y organización de coparentalidad, streaming palabra por palabra (inmediato en `reduced-motion`), preguntas sugeridas dinámicas y botón **Usar borrador en Mensajes**. |
| 6 | **Tareas** (`TasksScreen`) | Lista de pendientes del hogar/escuela/salud/intercambio; Captura rápida de nueva tarea; Swipe derecha (Completar) / Swipe izquierda (Posponer a mañana con Deshacer); Filtro flotante inferior por hijo. |
| 7 | **Salud** (`HealthScreen`) | Expedientes de Sofía y Mateo: peso, estatura, tipo de sangre, pediatra, alergias, cartilla de vacunas (aplicadas y próximas) y citas médicas programadas. |
| 8 | **Escuela** (`SchoolScreen`) | Datos escolares, maestra, horario semanal destacado, tareas escolares marcables por hijo, boleta de calificaciones y avisos escolares. |
| 9 | **Documentos** (`DocumentsScreen`) | Bóveda organizada con actas, CURP, pólizas, convenio y constancias con folio, categoría y fecha de actualización. |
| 10 | **Diario** (`DiaryScreen`) | Bitácora cálida de logros y momentos de Sofía y Mateo, botón de "Me encanta", etiquetas de celebración y formulario para agregar nuevos recuerdos. |
| 11 | **Reportes** (`ReportsScreen`) | Resumen financiero 50/50 por categoría e hijo, visualización de distribución de aportaciones adaptada a tema claro/oscuro y métricas de salud financiera (`FinancialHealthCard`). |

---

## 8. Modelo de Datos y Lógica Financiera

### 8.1 Entidades Principales (`src/types.ts`)
- `ChildProfile`: `id ('sofia' | 'mateo')`, `name`, `age`, `grade`, `school`, `avatar`, `emoji`, `accentBg`, `accentText`.
- `Expense`: `id`, `concept`, `category ('Colegiatura' | 'Útiles' | 'Doctor' | 'Ropa' | 'Actividades' | 'Otros')`, `amountMxn`, `dateLabel`, `paidBy ('mama' | 'papa')`, `child ('todos' | 'sofia' | 'mateo')`, `hasReceipt`, `receiptNote?`, `receiptImageUrl?`, `status ('pendiente' | 'liquidado' | 'rechazado')`, `rejectionReason?`, `confirmedAt?`.
- `SettlementRecord`: `id`, `dateLabel`, `amountMxn`, `method`, `itemsCount`, `isPartial?`, `remainingMxn?`, `payerLabel?`, `receiverLabel?`.
- `CustodyExchange` & `CustodyChangeProposal`: día, etiqueta de fecha, horario, lugar, dirección (`fromParent` → `toParent`), artículos a llevar, estado (`pendiente` | `confirmado`).
- `TaskItem`, `ChecklistItem`, `AgendaItem`, `ChatMessage`, `AiChatMessage`, `ChildHealthRecord`, `ChildSchoolRecord`, `FamilyDocument`, `DiaryEntry`.

### 8.2 Reglas de Negocio del Balance 50/50 (`src/utils/financialHealth.ts`)
1. Los gastos en estado **`rechazado`** se excluyen temporalmente del cálculo del saldo hasta ser aclarados o restaurados.
2. Cuando se filtra por un solo hijo (`sofia` o `mateo`), los gastos marcados para `'todos'` se ponderan al **50% (`weight = 0.5`)** para reflejar el costo proporcional de ese hijo.
3. El saldo neto se calcula como `(pagadoPendienteMama - pagadoPendientePapa) / 2`, ajustado por cualquier **abono parcial (`partialPaidMxn`)** confirmado antes de liquidar el total.
4. Al confirmar una **Liquidación total**, todos los gastos pendientes pasan a `liquidado` con fecha de confirmación, `partialPaidMxn` vuelve a `0` y se agrega un registro inmutable en `settlements`.

---

## 9. Stack Técnico y Estructura del Prototipo Actual

### 9.1 Dependencias Principales (`package.json`)
- **UI & Framework:** React `19.0.1`, TypeScript `7.0.2`, Vite `8.3.0`
- **Estilos:** Tailwind CSS `4.3.3` (`@tailwindcss/vite`)
- **Animaciones y gestos:** `motion` `12.23.24` (`motion/react`)
- **Iconografía:** `lucide-react` `0.546.0`

### 9.2 Organización de Carpetas
```text
src/
├── App.tsx                               # Shell Android móvil, navegación por swipe, estado global y modales
├── index.css                             # Tokens Liquid Glass (claro/oscuro), tipografía, Touch Sheen, accesibilidad
├── types.ts                              # Modelos TypeScript de toda la app
├── theme/
│   └── designTokens.ts                   # Tokens de diseño, alturas WCAG y física de movimiento
├── data/
│   └── mockData.ts                       # Datos iniciales de Mariana, Carlos, Sofía y Mateo (MXN)
├── utils/
│   ├── androidMobile.ts                  # Háptica Android, Touch Sheen global y plantillas WhatsApp
│   ├── financialHealth.ts                # Motor de cálculo 50/50 y salud financiera
│   └── localAiHelper.ts                  # Motor local de respuestas respetuosas y sugerencias
├── components/
│   ├── AndroidMobilePrimitives.tsx       # PullToRefresh, SwipeActionRow, NumericAmountKeypad, LiquidContextMenu, useLongPress
│   ├── MotionPrimitives.tsx              # DraggableBottomSheet (snap points), HapticButton, CountUpMxn, EmptyStateCard
│   ├── BottomNav.tsx                     # Barra inferior flotante Liquid Glass + botón + FAB
│   ├── AddExpenseSheet.tsx               # Captura rápida con cámara + teclado numérico
│   ├── SettleModal.tsx                   # Liquidación total / pago parcial con teclado numérico
│   ├── EmergencyKitSheet.tsx             # Modo Emergencia / Botiquín SOS con marcado tel:
│   ├── WhatsAppShareSheet.tsx            # Resumen compartible por WhatsApp
│   ├── ScreenHeader.tsx                  # Encabezado translúcido sticky
│   ├── ChildFilterTabs.tsx               # Selector por hijo
│   ├── FinancialHealthCard.tsx           # Tarjeta de balance y métricas
│   ├── MoreMenuSheet.tsx                 # Menú de pantallas secundarias
│   ├── NotificationsSheet.tsx            # Centro de notificaciones
│   ├── SettingsSheet.tsx                 # Preferencias de tema y tamaño de texto
│   ├── ToneSelectorSheet.tsx             # Selector de tono para mensajes
│   ├── WelcomeOnboarding.tsx             # Bienvenida inicial
│   ├── BrandLogo.tsx & ChildAvatar.tsx   # Identidad visual y avatares
└── screens/
    ├── HomeScreen.tsx                    # Inicio + Entrega/Recogida de hoy
    ├── CalendarScreen.tsx                # Calendario deslizable Mes/Semana + long-press
    ├── ExpensesScreen.tsx                # Gastos 50/50 + swipe + expansión layout + filtro inferior
    ├── MessagesScreen.tsx                # Mensajería respetuosa
    ├── TasksScreen.tsx                   # Tareas con swipe completar/posponer
    ├── AiAssistantScreen.tsx             # Asistente de coparentalidad
    ├── HealthScreen.tsx                  # Expediente médico
    ├── SchoolScreen.tsx                  # Seguimiento escolar
    ├── DocumentsScreen.tsx               # Bóveda de documentos
    ├── DiaryScreen.tsx                   # Diario familiar
    └── ReportsScreen.tsx                 # Reportes financieros
```

---

## 10. Guía de Portabilidad a App Nativa Android (Kotlin + Jetpack Compose)

Si se decide compilar esta especificación como aplicación nativa `.apk` / `.aab` para Google Play (sin código web ni iOS), este es el mapeo directo recomendado:

| Elemento del Diseño | Implementación Nativa Android (Kotlin / Compose) |
| :--- | :--- |
| Vidrio Líquido (`backdrop-filter`) | `Modifier.blur()` (Android 12+ RenderEffect) / librería Haze + bordes `Brush.linearGradient` |
| Swipe-to-Action (Gastos y Tareas) | `SwipeToDismissBox` (Material 3) con fondos degradados azul/coral y `SnackbarHost` con acción *Deshacer* |
| Pull-to-Refresh gota líquida | `PullToRefreshBox` (Material 3) con indicador personalizado |
| Hojas inferiores con puntos de anclaje | `ModalBottomSheet` con `SheetState` (`PartiallyExpanded` / `Expanded`) |
| Háptica Android | `HapticFeedbackType` / `VibratorManager` (`VibrationEffect.createWaveform`) |
| Presión sostenida (480ms) | `Modifier.combinedClickable(onClick = ..., onLongClick = ...)` + `DropdownMenu` o diálogo flotante |
| Escaneo de ticket con cámara | `CameraX` o `ActivityResultContracts.TakePicture` + almacenamiento en Room/Firebase Storage |
| Llamadas SOS y WhatsApp | `Intent(Intent.ACTION_DIAL, Uri.parse("tel:..."))` e `Intent(Intent.ACTION_VIEW, Uri.parse("https://wa.me/?text=..."))` |
| Persistencia offline-first | `Room` (SQLite local) + sincronización en tiempo real (Firestore / backend seguro) |
| Accesibilidad Android | `TalkBack` (`semantics {}`), respeto a `FontScale` del sistema y `AnimatorDurationScale` |
