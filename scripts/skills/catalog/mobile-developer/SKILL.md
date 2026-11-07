---
name: mobile-developer
description: Production-grade mobile app engineering skill for Flutter and Android/iOS. Covers clean layered architecture (Presentation, Domain, Data), offline-first caching, memory leak prevention, high-framerate rendering (60/120 fps), secure token storage, and resilient error recovery. Use when developing mobile features, debugging performance/jank, or structuring robust mobile codebases.
---

# Mobile Developer (Flutter & Native Production Standards)

Guía de ingeniería y mejores prácticas para el desarrollo de aplicaciones móviles fluidas, seguras y de nivel de producción en Flutter (Android e iOS).

## 1. Arquitectura en Capas (Layered Clean Architecture)

Toda pantalla o feature móvil debe respetar una separación estricta de responsabilidades:

```text
apps/mobile-flutter/lib/
  ├── screens/         # Capa de Presentación (Stateful/Stateless Widgets, navegación)
  ├── widgets/         # Componentes visuales reutilizables, aislados de llamadas de red
  ├── services/        # Capa de Datos / Red (Llamadas HTTP a la API Fastify, try/catch, parseo)
  ├── models/          # Modelos de datos inmutables con fromJson y toJson seguros
  └── theme/           # Tokens tipográficos y de color oficiales del proyecto
```

### Reglas Críticas de Implementación

1. **Nunca realizar llamadas HTTP directamente en un Widget:**
   * La lógica de red debe vivir en `services/` (ej. `ApiService`, `CustodyService`, `ExpensesService`).
2. **Serialización Segura de Fechas y Números:**
   * Al mapear JSON, nunca asumir tipos estrictos sin parseo seguro:

     ```dart
     DateTime? parseDate(dynamic v) => v == null ? null : DateTime.tryParse(v.toString());
     double parseDouble(dynamic v) => double.tryParse(v.toString()) ?? 0.0;
     ```

3. **Manejo Resiliente de Estados:**
   * Toda vista que consume datos asíncronos debe manejar explícitamente 4 estados:
     * **Cargando:** Shimmer skeleton sutil o spinner centrado.
     * **Éxito con datos:** Renderizado ordenado.
     * **Vacío (Empty State):** Mensaje amigable con botón de acción.
     * **Error de conexión:** Mensaje claro con botón de reintento (*Retry*).

---

## 2. Prevención de Fugas de Memoria (Memory Leak Prevention)

Las aplicaciones que permanecen en segundo plano sufren bloqueos si no liberan recursos. Reglas obligatorias en `dispose()`:

* **Controladores:** Cancelar y liberar siempre `TextEditingController`, `ScrollController`, `TabController` y `AnimationController`.

  ```dart
  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  ```

* **Suscripciones a Streams:** Cancelar `StreamSubscription` (`_subscription?.cancel()`).
* **Timers:** Detener temporizadores periódicos (`_timer?.cancel()`).

---

## 3. Optimización de Framerate y Jank (Samsung A55 / Oppo A38 / S22)

Para mantener una tasa constante de 60/120 fps sin tirones visuales:

* **Listas Infinitas:** Utilizar `ListView.builder` o `SliverList` con `itemExtent` o estimaciones fijas para evitar layout passes repetidos.
* **Const Constructors:** Anteponer `const` en todos los widgets estáticos para que el motor de Flutter no los reconstruya en cada `setState`.
* **RepaintBoundaries:** Envolver gráficos complejos, animaciones o elementos que cambian con frecuencia en un widget `RepaintBoundary`.
* **Optimización de Imágenes:**
  * No decodificar fotos en su tamaño original de 12MP en listas. Utilizar `cacheWidth` y `cacheHeight` en `Image.file` o `Image.network` para reducir uso de RAM hasta un 80%.

---

## 4. Almacenamiento Seguro y Tokens

* Los tokens JWT y credenciales sensibles **nunca** deben almacenarse en `SharedPreferences` en texto plano.
* Utilizar `flutter_secure_storage` respaldado por **Android Keystore** y **Apple Keychain**.
