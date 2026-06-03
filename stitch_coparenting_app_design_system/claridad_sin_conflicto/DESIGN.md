---
name: Claridad sin Conflicto
colors:
  surface: '#f8f9ff'
  surface-dim: '#cbdbf5'
  surface-bright: '#f8f9ff'
  surface-container-lowest: '#ffffff'
  surface-container-low: '#eff4ff'
  surface-container: '#e5eeff'
  surface-container-high: '#dce9ff'
  surface-container-highest: '#d3e4fe'
  on-surface: '#0b1c30'
  on-surface-variant: '#424754'
  inverse-surface: '#213145'
  inverse-on-surface: '#eaf1ff'
  outline: '#727785'
  outline-variant: '#c2c6d6'
  surface-tint: '#005ac2'
  primary: '#0058be'
  on-primary: '#ffffff'
  primary-container: '#2170e4'
  on-primary-container: '#fefcff'
  inverse-primary: '#adc6ff'
  secondary: '#006c49'
  on-secondary: '#ffffff'
  secondary-container: '#6cf8bb'
  on-secondary-container: '#00714d'
  tertiary: '#825100'
  on-tertiary: '#ffffff'
  tertiary-container: '#a36700'
  on-tertiary-container: '#fffbff'
  error: '#ba1a1a'
  on-error: '#ffffff'
  error-container: '#ffdad6'
  on-error-container: '#93000a'
  primary-fixed: '#d8e2ff'
  primary-fixed-dim: '#adc6ff'
  on-primary-fixed: '#001a42'
  on-primary-fixed-variant: '#004395'
  secondary-fixed: '#6ffbbe'
  secondary-fixed-dim: '#4edea3'
  on-secondary-fixed: '#002113'
  on-secondary-fixed-variant: '#005236'
  tertiary-fixed: '#ffddb8'
  tertiary-fixed-dim: '#ffb95f'
  on-tertiary-fixed: '#2a1700'
  on-tertiary-fixed-variant: '#653e00'
  background: '#f8f9ff'
  on-background: '#0b1c30'
  surface-variant: '#d3e4fe'
  surface-page: 'linear-gradient(135deg, #F8FAFC 0%, #EFF6FF 50%, #F1F5F9 100%)'
  brand-deep: '#1E40AF'
  status-critical: '#EF4444'
  status-pending: '#EA580C'
  category-education: '#DBEAFE'
  category-health: '#FEE2E2'
  category-clothing: '#F3E8FF'
  profile-mama: 'linear-gradient(to right, #F87171, #DB2777)'
typography:
  display-lg:
    fontFamily: Inter
    fontSize: 36px
    fontWeight: '700'
    lineHeight: '1.2'
  headline-h1:
    fontFamily: Inter
    fontSize: 24px
    fontWeight: '700'
    lineHeight: '1.2'
  headline-h2:
    fontFamily: Inter
    fontSize: 20px
    fontWeight: '700'
    lineHeight: '1.3'
  body-bold:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '700'
    lineHeight: '1.5'
  body-base:
    fontFamily: Inter
    fontSize: 16px
    fontWeight: '400'
    lineHeight: '1.5'
  body-sm:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '400'
    lineHeight: '1.5'
  label-md:
    fontFamily: Inter
    fontSize: 14px
    fontWeight: '600'
    lineHeight: '1.4'
  caption:
    fontFamily: Inter
    fontSize: 12px
    fontWeight: '500'
    lineHeight: '1.4'
rounded:
  sm: 0.25rem
  DEFAULT: 0.5rem
  md: 0.75rem
  lg: 1rem
  xl: 1.5rem
  full: 9999px
spacing:
  base: 4px
  gap-inline: 8px
  gap-component: 12px
  padding-standard: 16px
  padding-large: 20px
  margin-section: 32px
  container-max: 1280px
---

## Brand & Style

The core philosophy of the design system is **"Claridad sin Conflicto"** (Clarity without Conflict). The brand personality is professional, empathetic, and human-centric, designed to lower emotional friction in high-stress domestic situations.

The design style leans into **Minimalism** with a **High-Contrast Dashboard** approach. It utilizes heavy whitespace to provide "breathability" and a clear mental model. The visual tone is structured and objective, ensuring that communication between parties remains functional and neutral. Visual hierarchy is established through purposeful color application rather than decorative elements, prioritizing information density without overwhelming the user.

## Colors

The palette is strategically divided into trust, success, and attention tiers.

- **Primary (Blue):** Used for interactive elements and navigation to evoke stability and trust.
- **Secondary (Green):** Reserved for "Success" actions, such as settling expenses or confirming events.
- **Tertiary (Yellow):** Applied to "Attention" items, specifically pending tasks or planning states.
- **Neutral (Slate/Slate):** Used for structural integrity and secondary text to maintain a calm, unbiased interface.

**Category Color Strategy:** Expenses and events use a soft background (100-level) with high-contrast text (800-level) for maximum legibility. The **Balance Banner** utilizes a high-contrast dark blue gradient to anchor financial data as a primary visual landmark.

## Typography

This design system uses a single-family font stack, **Inter**, to maintain a systematic and utilitarian feel. Hierarchy is primarily driven by font weight and color rather than drastic size shifts.

- **Headlines:** Use `Slate-900` to ground the information.
- **Body Text:** Primary body text uses `Slate-600` to reduce visual harshness while maintaining accessibility.
- **Metadata:** Captions and timestamps use `Slate-500` to sit back in the visual hierarchy.
- **Mobile Scaling:** Large displays for financial balances should scale down to `28px` on mobile devices to prevent horizontal overflow.

## Layout & Spacing

The system follows a strict **4px/8px rhythm**. 

### Grid Model
- **Fluid Grid:** A 12-column system is used for desktop, reflowing to a 1-column stack for mobile.
- **Container:** Content is centered with a max-width of `1280px` (`max-w-7xl`).
- **Gutters:** Responsive gutters transition from `16px` on mobile to `32px` on desktop.

### Spacing Philosophy
Consistent vertical flow is maintained using `32px` (8 units) between major sections (Events, Expenses, Tasks). Internal card padding is standardized at `20px` to ensure touch targets are accessible and content feels spacious.

## Elevation & Depth

Visual hierarchy is conveyed through **Tonal Layering** and **Functional Elevation**.

- **Surface Tiering:** The page background uses a subtle slate-to-blue gradient. Content lives on `White` surfaces. Inner descriptions and completed items use `Slate-50` to recede.
- **Shadows:**
  - `Shadow-SM`: Used for the sticky header to separate the navigation layer.
  - `Shadow-LG`: Reserved for primary CTAs and the active "Child Selector" to signify prominence.
  - `Hover-Shadow`: All interactive cards must transition to a larger shadow depth on hover to provide tactile feedback.
- **Backdrop:** A `Blur-MD` is applied to the sticky header to maintain user context during vertical scrolling.

## Shapes

The shape language is designed to feel warm and accessible, avoiding sharp "legal" corners.

- **Main Cards:** Use a **12px (xl)** radius to anchor the dashboard layout.
- **Buttons & Inputs:** Use an **8px (lg)** radius for a compact, interactive feel.
- **Status Badges:** Use a **4px** radius to distinguish them from interactive buttons.
- **Profiles & Avatars:** Always **Full (9999px)** to humanize the user identity.
- **Borders:** A consistent `1px` border in `Slate-200` is used for all containers to provide structure without the weight of heavy shadows.

## Components

### Cards (Events, Expenses, Tasks)
All items follow a "Card-per-Item" strategy.
- **Background:** White with a `Slate-200` border.
- **Header:** Title in `Body-Bold` with a `Lucide` icon for category shorthand.
- **Hover:** Transition to `Shadow-LG` and reveal the "Trash" action icon at `opacity-100`.

### Buttons
- **Primary:** Gradient `Blue-500` to `Blue-600` with white text.
- **Success (Expenses):** Gradient `Green-500` to `Green-600`.
- **Secondary:** White background with `Slate-200` border and `Slate-600` text.

### Category Badges (Chips)
Small, non-interactive tags with 100-level background colors and 800-level text. They must include a representative emoji (e.g., 🎨 for Activities, 🏥 for Health).

### The Balance Banner
A high-impact component with a dark blue gradient background. Monetary values must be displayed in `Display-LG` (36px) weight `700` for immediate visibility.

### Inputs & Fields
White background, `8px` radius, `1px` border. Active states must use a `2px` border in `Blue-300` to indicate focus without "error-state" confusion.