# CoParenting MX — Vista Previa y Plan de Rediseño Glassmorphism

Transformación visual integral de **CoParenting MX** hacia un sistema de **vidrio esmerilado suave y altamente legible** en modo claro cálido y modo oscuro bosque, manteniendo intacta la calidez de la marca, la accesibilidad WCAG AA y todos los flujos interactivos actuales.

---

## Vista Previa de Diseño (Antes de Implementar)

### Modo Claro Cálido · Crema `#FFF8F0` + Vidrio Esmerilado Suave
![Vista previa Glassmorphism Modo Claro](/src/assets/images/glassmorphism_light_preview_1795509188536.jpg)

### Modo Oscuro Bosque · Noche `#0C1C14` + Vidrio Ahumado Luminoso
![Vista previa Glassmorphism Modo Oscuro](/src/assets/images/glassmorphism_dark_preview_1795509188492.jpg)

---

## Decisiones Confirmadas y Revisión

> [!IMPORTANT]
> Este plan resume las preferencias confirmadas en la entrevista de diseño antes de modificar el código de la aplicación. Si deseas ajustar la transparencia, los destellos de fondo o el contraste en algún componente, puedes indicarlo antes de aprobar.

- **Intensidad del vidrio (Confirmado)**: Vidrio esmerilado suave y muy legible (opacidad equilibrada entre 68% y 82% con desenfoque medido `12px–16px` y borde especular sutil de `1px`, priorizando lectura clara al sol y en noche).
- **Cobertura de temas (Confirmado)**: Ambos temas sincronizados — **Claro crema cálido** (`#FFF8F0`) y **Oscuro bosque** (`#0C1C14`), respetando el modo automático del sistema y la preferencia manual de **Ajustes**.
- **Alcance en la interfaz (Confirmado)**: Toda la interfaz — fondo ambiental orgánico, encabezados fijos, tarjeta hero de balance 50/50, tarjetas de contenido e ítems expandibles, chips y filtros segmentados, botones primarios/secundarios/inactivos, barra inferior flotante y hojas modales deslizables.
- **Accesibilidad y movimiento (Por defecto recomendado)**: Mantener objetivos táctiles mínimos de `48px`, tipografía tabular en montos MXN y respaldo automático con menor translucidez cuando el dispositivo active reducción de transparencia o movimiento (`prefers-reduced-motion` / `prefers-reduced-transparency`).

---

## 1. Visión General y Concepto

- **Qué entrega este rediseño**: Eleva la experiencia visual de CoParenting MX de superficies opacas planas a capas translúcidas táctiles de vidrio esmerilado que flotan sobre una atmósfera orgánica cálida, creando una jerarquía espacial inmediata sin perder serenidad ni claridad financiera.
- **Audiencia y contexto de uso**: Madres y padres en coparentalidad en México (Mariana y Carlos) que revisan entregas, gastos 50/50 y mensajes en movilidad — muchas veces con una sola mano, con prisa y en condiciones variables de luz.
- **Valor principal**: Separar visualmente los niveles de profundidad (lienzo ambiental → tarjetas de contenido → controles flotantes y modales) para escanear balances, filtros y acciones en menos tiempo con una sensación contemporánea, cálida y confiable.

---

## 2. Experiencia de Usuario y Diseño Visual

### Flujos Clave Impactados
1. **Inicio y Balance 50/50**: Al abrir la app, el fondo ambiental cálido da profundidad sutil detrás de la tarjeta de balance verde bosque translúcido; las tarjetas de próxima entrega, agenda y atajos conservan un solo nivel de elevación con reflejo superior nítido.
2. **Gastos 50/50 y Filtros Interactivos**: Al desplazarse por el historial, el encabezado fijo de vidrio esmerilado difumina suavemente el contenido que pasa por debajo mientras los filtros de hijos y estado muestran pastillas de cristal con estado activo destacado; las tarjetas expandibles mantienen su fluidez de `layout`.
3. **Navegación y Acciones Rápidas**: La cápsula inferior flotante de 5 destinos se integra como vidrio esmerilado continuo junto al botón coral **«+»**, y al abrir cualquier hoja inferior (Registrar gasto, Liquidar saldo, Más, Notificaciones o Ajustes) el panel deslizable muestra vidrio de alta densidad sobre un velo suave.

### Identidad Visual y Sistema de Capas
- **Dirección estética**: *Warm Frosted Glass* — vidrio arquitectónico suave, orgánico y humano (sin brillos neón, sin saturación estridente ni apariencia fría/corporativa).
- **Atmósfera y Paleta Dual**:
  - *Modo Claro (`--color-cream: #FFF8F0`)*: Lienzo crema cálido con 3 halos difuminados estáticos de baja opacidad en verde salvia (`#14532D` al 10–14%), coral durazno (`#FF6B4A` al 10–13%) y ámbar miel (`#F59E0B` al 10%) para que el vidrio revele profundidad real sin distraer la lectura.
  - *Modo Oscuro (`#0C1C14`)*: Lienzo noche bosque con halos suaves en esmeralda (`#1F6F45`), ámbar cálido profundo (`#92400E`) y terracota tenue (`#B83B1F`) detrás de cristales ahumados (`rgba(19, 41, 30, 0.64)`) perfilados con hilo especular menta (`rgba(140, 224, 172, 0.22)`).
  - *Presupuesto 60-30-10*: 60% lienzo atmosférico calmo, 30% superficies de vidrio neutro y bordes especulares, 10% acentos de intención (verde bosque `#14532D` / `#8CE0AC` para estados activos y coral `#FF6B4A` exclusivamente para el botón «+» y foco accesible).
- **Tipografía y Jerarquía**: Se conservan **Quicksand** (títulos y cifras display) y **Nunito** (cuerpo y controles), manteniendo numerales tabulares (`tabular-nums`), escala `Normal / Grande` y compensación óptica en modo oscuro para que el texto sobre vidrio nunca pierda grosor ni contraste ($\ge 4.5:1$).
- **Sistema de Superficies Glassmorphism (4 niveles consistentes)**:
  - *Nivel 1 — Superficies secundarias, chips e inputs*: Vidrio ligero (`blur(10px)`), relleno translúcido suave (`rgba(255,255,255,0.58)` claro / `rgba(25,51,38,0.55)` oscuro) y borde especular fino.
  - *Nivel 2 — Tarjetas principales y botones de vidrio*: Vidrio esmerilado balanceado (`blur(14px)`), relleno legible (`rgba(255,255,255,0.72)` claro / `rgba(19,41,30,0.66)` oscuro), borde superior luminoso y sombra suave de una sola elevación.
  - *Nivel 3 — Encabezados fijos y barra de navegación flotante*: Vidrio denso (`blur(16px)` + `saturate(150%)`) para garantizar lectura impecable al hacer scroll detrás de ellos, manteniendo el tope móvil de altura fija $\le 15\%$ del viewport.
  - *Nivel 4 — Hojas modales y diálogos*: Cristal de alta opacidad (`82%–86%`) para que formularios y confirmaciones financieras sean 100% nítidos sin competir con el fondo.

### Interacción y Movimiento
- Se conservan todas las físicas de resorte de 2 fotogramas clave (`SPRING_SOFT`, `SPRING_NAV`, `SPRING_SHARED`, `SPRING_SHEET`), la compresión táctil al presionar y las transiciones de elemento compartido entre Inicio, Gastos y Liquidar.
- Los botones y chips de vidrio responden en $\le 160\text{ms}$ intensificando sutilmente el brillo de su borde especular al hover/tap.
- Bajo `prefers-reduced-motion`, el movimiento se reemplaza por el desvanecimiento de `100ms` sin animaciones de rebote ni escalas.

---

## 3. Decisiones Clave de Producto y Compromisos

- **Legibilidad WCAG AA sobre Translucidez**:
  - *Enfoque elegido*: Vidrio esmerilado con opacidad controlada (68%–86% según jerarquía) y halos ambientales de baja saturación ubicados en zonas periféricas.
  - *Por qué*: Un glassmorphism demasiado transparente degrada la lectura de montos financieros y fechas en pantallas móviles bajo luz natural.
  - *Alternativas descartadas*: Vidrio ultraligero (<35% opacidad) o degradados vibrantes saturados detrás de listas densas.
- **Capa Ambiental Fija y Rendimiento GPU**:
  - *Enfoque elegido*: Una única capa ambiental fija detrás del contenido dentro del marco móvil (sin animar desenfoques en scroll) y desenfoque limitado a `10px–16px` exclusivamente en las superficies visibles.
  - *Por qué*: Mantiene 60 fps fluidos durante el scroll de `.expenses-list-container` y las transiciones de `motion/react` en dispositivos móviles.
  - *Alternativas descartadas*: Animar `backdrop-filter` dinámicamente o apilar múltiples capas borrosas anidadas (tarjetas con blur dentro de tarjetas con blur).
- **Coherencia con el Sistema de Tokens Existente**:
  - *Enfoque elegido*: Evolucionar las clases y variables centrales del sistema de diseño (`.ui-card`, `.ui-card-interactive`, `.ui-surface-muted`, `.ui-input-md`, controles S/M/L, encabezados, barra inferior y hojas modales) para propagar el vidrio uniformemente en las 11 pantallas sin duplicar estilos.
  - *Por qué*: Garantiza consistencia absoluta entre claro/oscuro, evita contradicciones de contraste y facilita ajustes finos desde un único punto.

---

## 4. Arquitectura Técnica y Estrategia Visual *(Referencia Técnica)*

### Diagrama de Capas y Propagación de Tokens

```
┌──────────────────────────────────────────────────────────────────────┐
│  Capa 0 · Lienzo Ambiental Fijo (Claro #FFF8F0 / Oscuro #0C1C14)     │
│  Halos orgánicos difuminados (verde salvia · coral suave · ámbar)    │
└───────────────────────────────┬──────────────────────────────────────┘
                                │ se filtra detrás de
┌───────────────────────────────▼──────────────────────────────────────┐
│  Sistema Central de Tokens Glass (Variables CSS + Utilidades UI)     │
│  --glass-bg-{1..4} · --glass-border · --glass-highlight · blur 10-16 │
└───────────┬───────────────────┬───────────────────┬──────────────────┘
            │                   │                   │
            ▼                   ▼                   ▼
┌───────────────────┐ ┌───────────────────┐ ┌──────────────────────────┐
│  Navegación y     │ │  Tarjetas y       │ │  Controles Interactivos  │
│  Chrome Fijo      │ │  Contenido        │ │  y Superposiciones       │
├───────────────────┤ ├───────────────────┤ ├──────────────────────────┤
│ • Encabezado fijo │ │ • Hero Balance    │ │ • Chips de hijos/estado  │
│   (blur 16px)     │ │   vidrio bosque   │ │ • Botones primarios y    │
│ • Barra inferior  │ │ • Tarjetas gastos │ │   secundarios de vidrio  │
│   flotante glass  │ │   e inicio (14px) │ │ • Inputs translúcidos    │
│ • Botón coral «+» │ │ • Filas y grupos  │ │ • Hojas modales (84%)    │
└───────────────────┘ └───────────────────┘ └──────────────────────────┘
```

### Modelo de Estado y Comportamiento
- **Sin cambios en datos ni lógica de negocio**: Todos los datos de ejemplo (Sofía, Mateo, 6 gastos por $8,950 MXN, balance +$1,850 MXN, calendario, mensajes, diario, salud, escuela, documentos, tareas y asistente IA) permanecen intactos.
- **Sincronización de Tema Dual**: Los tokens glass reaccionan automáticamente al atributo `[data-theme="dark"]` existente en el documento raíz, garantizando pares exactos de fondo, texto y borde en ambos modos sin parpadeos ni reglas de inversión frágiles.
- **Respaldo de Accesibilidad**: Mediante consultas de medios estándar (`@supports not (backdrop-filter: blur(1px))` y `@media (prefers-reduced-transparency: reduce)`), las superficies pasan automáticamente a una opacidad mayor (`94%–98%`) para preservar legibilidad universal en cualquier navegador o ajuste del sistema.
