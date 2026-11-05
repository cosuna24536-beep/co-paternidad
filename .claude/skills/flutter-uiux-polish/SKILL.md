---
name: flutter-uiux-polish
description: Directrices y auditoría de UI/UX para CoParenting MX en Flutter. Aplica tokens de diseño, microinteracciones, ergonomía móvil, feedback háptico y estados vacíos empáticos.
---

# Flutter UI/UX Polish — CoParenting MX

Esta skill establece las directrices de diseño y experiencia de usuario (UI/UX) específicas para **CoParenting MX**, diseñadas para transmitir paz mental, reducir la fricción en situaciones de conflicto y maximizar la retención y conversión.

---

## 1. Principios de Diseño Humano-Céntrico

- **Tono Visual y Emocional:** El usuario acude a la app en momentos de alta carga emocional (custodia, pensión, visitas, emergencias médicas). Las pantallas deben sentirse seguras, ordenadas y reconfortantes, nunca punitivas ni caóticas.
- **Micro-Copy Empático:** Evitar lenguaje legalista o acusatorio en la UI.
  - *No:* "El usuario no ha pagado la pensión".
  - *Sí:* "Pendiente de conciliación familiar".
  - *No:* "Sin datos registrados".
  - *Sí:* "Paz financiera: Cuentas claras y sin saldos pendientes".
- **Empty States Significativos:** Ninguna pantalla debe quedar en blanco. Cada estado vacío debe incluir:
  1. Un icono o ilustración suave.
  2. Un título reconfortante.
  3. Un subtítulo explicativo de 1–2 líneas.
  4. Un botón de acción claro (CTA) para invitar a crear el primer registro.

---

## 2. Sistema de Diseño (`lib/theme/app_theme.dart`)

- **NUNCA hardcodear valores hexadecimales (`Color(0xFF...)`) en widgets.**
  - Usar siempre `Theme.of(context).colorScheme.*` o constantes de `AppTheme`.
  - Colores clave de Dark Mode:
    - Fondo: `AppTheme.backgroundDark` (`#090D16`)
    - Superficies / Cards: `AppTheme.surfaceDark` (`#111827`)
    - Bordes / Separadores: `AppTheme.outlineDark` (`#1F2937`)
    - Primario (Acciones): `AppTheme.primaryDark` (`#4D8EFF`)
    - Éxito / Confirmación: `AppTheme.secondaryDark` (`#10B981`)
    - Alertas suaves: `AppTheme.tertiaryDark` (`#F59E0B`)
- **Tipografía:**
  - `GoogleFonts.inter()` ya configurada en el tema base.
  - Jerarquía clara: Títulos en `w600`/`w700`, cuerpo en `w400`/`w500`, labels en `w500` con tracking legible.

---

## 3. Ergonomía Móvil y Zonas de Pulgar

Probado en dispositivos reales (Samsung Galaxy A55 y Oppo A38):
- **Tercio Inferior de la Pantalla:** Los botones de acción principal (CTA), sliders y filtros frecuentes deben ubicarse preferentemente en la mitad/tercio inferior accesible con el pulgar.
- **Área Táctil Mínima:** Todos los elementos interactivos (botones, iconos, chips) deben tener un tamaño mínimo de **48x48 dp** (`hitTestBehavior: HitTestBehavior.opaque`).
- **Separación de Botones Destructivos:** Los botones de "Eliminar", "Cancelar acuerdo" o "Rechazar" deben estar visualmente separados del botón principal y requerir confirmación modal explícita.

---

## 4. Microinteracciones y Feedback Sensorial

- **Feedback Háptico:**
  ```dart
  import 'package:flutter/services.dart';

  // Al tocar un botón de confirmación o enviar propuesta:
  HapticFeedback.lightImpact();

  // Al completar una acción crítica o acuerdo exitoso:
  HapticFeedback.mediumImpact();

  // En caso de error de validación:
  HapticFeedback.selectionClick();
  ```
- **Transiciones y Animaciones:**
  - Duraciones estándar: `200ms` a `300ms` con curvas `Curves.easeInOutCubic` o `Curves.easeOutQuad`.
  - Usar `AnimatedSwitcher` para cambios de estado en banners (ej. banner de custodia pasando de "Configurar" a "Esperando confirmación").
  - Sliders interactivos (como el split 50/50 de gastos) deben responder en tiempo real con números dinámicos y color activo.

---

## 5. Checklist de Auditoría UI/UX al Crear/Modificar Pantallas

- [ ] ¿Los colores respetan `AppTheme` y funcionan en modo claro y oscuro?
- [ ] ¿Hay un Empty State reconfortante si la lista viene vacía de la API?
- [ ] ¿El formulario maneja el teclado sin provocar overflow (`SingleChildScrollView` o `ResizeToAvoidBottomInset`)?
- [ ] ¿Los botones críticos tienen retroalimentación táctil (`HapticFeedback`)?
- [ ] ¿Los textos son respetuosos, claros y sin jerga jurídica agresiva?
- [ ] ¿Los elementos táctiles miden al menos 48x48 dp?
