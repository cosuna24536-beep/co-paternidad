---
name: uiux-designer
description: Comprehensive UI/UX design intelligence skill. Provides modern design tokens, color palettes for light and dark modes, typography pairings, WCAG accessibility standards, non-adversarial UX guidelines, and component patterns. Use when designing new mobile/web screens, refining design systems, or improving usability and visual polish.
---

# UI/UX Designer & Design System Intelligence Skill

Guía maestra de diseño de interfaces, sistemas de diseño y directrices de usabilidad para productos digitales enfocados en alta usabilidad y reducción de estrés emocional.

## 1. Filosofía de Diseño No-Adversarial (Non-Adversarial UX)

En aplicaciones de familia, custodia y co-paternidad, los usuarios a menudo interactúan bajo altos niveles de tensión o fatiga. El diseño debe actuar como un mediador silencioso:

1. **Tonos Visuales Neutrales:**
   * Evitar rojos alarmantes en balances financieros rutinarios. Utilizar azul pizarra (`#64748B`), verde esmeralda suave (`#10B981`) para cuentas al día, y ámbar cálido (`#F59E0B`) para saldos pendientes.
2. **Claridad Inmediata (Glanceability):**
   * El usuario debe entender el estado de su día ("¿Dónde duermen mis hijos hoy?") en menos de 1 segundo con tipografía clara y tarjetas de contraste elevado.
3. **Confirmaciones Reversibles y Acciones Seguras:**
   * En solicitudes de intercambio o cambios de planes, evitar diálogos intimidatorios. Proporcionar opciones de *"Proponer alternativa"* en lugar de solo *"Rechazar"*.
4. **Empty States Empáticos:**
   * Cuando no hay eventos o gastos registrados, mostrar ilustraciones acogedoras y microcopys que transmitan paz ("Todo en orden. No tienes pendientes esta semana.").

---

## 2. Sistema de Tokens Visuales — CoParenting MX

### Paleta Oficial

| Token | Modo Claro | Modo Oscuro | Propósito |
| :--- | :--- | :--- | :--- |
| **`surfaceBackground`** | `#F8FAFC` (Slate 50) | `#080E1E` (Deep Midnight) | Fondo principal de la ventana |
| **`surfaceCard`** | `#FFFFFF` | `#111A30` (Navy Card) | Tarjetas y contenedores |
| **`surfaceCardElevated`** | `#F1F5F9` | `#172342` | Modales y diálogos flotantes |
| **`primaryBrand`** | `#2563EB` (Cobalt 600) | `#3B82F6` (Cobalt 500) | Acciones primarias y navegación activa |
| **`primaryAccent`** | `#0284C7` (Sky 600) | `#38BDF8` (Sky 400) | Badges y elementos interactivos secundarios |
| **`textPrimary`** | `#0F172A` (Slate 900) | `#F8FAFC` (Slate 50) | Títulos y datos principales |
| **`textSecondary`** | `#64748B` (Slate 500) | `#94A3B8` (Slate 400) | Subtítulos y descripciones |
| **`statusSuccess`** | `#16A34A` | `#22C55E` | Pagos saldados y acuerdos aprobados |
| **`statusWarning`** | `#D97706` | `#F59E0B` | Solicitudes de cambio pendientes |

### Escala Tipográfica (Base: Segoe UI / Inter / Roboto)

* **Display / Hero:** 32–36 px · Bold · Letter spacing -0.5px
* **Title Large (AppBars):** 20–22 px · SemiBold · Letter spacing 0
* **Title Medium (Cards):** 16–18 px · SemiBold
* **Body Regular:** 14–15 px · Regular · Line height 1.5
* **Caption / Tags:** 12–13 px · Medium · Letter spacing +0.2px

---

## 3. Guía de Microinteracciones y Háptica

* **Feedback Táctil:**
  * `HapticFeedback.lightImpact()`: Al seleccionar un día en el calendario o cambiar de pestaña.
  * `HapticFeedback.mediumImpact()`: Al guardar un gasto o enviar una solicitud.
  * `HapticFeedback.vibrate()`: Únicamente en alertas urgentes o confirmaciones de borrado.
* **Transiciones de Pantalla:**
  * Usar curvas de aceleración naturales (`Curves.easeOutCubic`) con duraciones entre 200ms y 300ms. Evitar animaciones lentas o recargadas.
* **Modo Oscuro Impecable:**
  * Al alternar entre modo claro y oscuro, aplicar transiciones fluidas de color sin parpadeos blancos.
