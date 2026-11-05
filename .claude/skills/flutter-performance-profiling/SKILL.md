---
name: flutter-performance-profiling
description: Reglas de rendimiento, perfilado y optimización de memoria/frames en Flutter para CoParenting MX, garantizando 60–120 fps en gamas medias (Oppo A38, Galaxy A55).
---

# Flutter Performance & Profiling — CoParenting MX

Esta skill define los estándares y procedimientos para evitar *jank* (pérdida de cuadros), optimizar la memoria y asegurar una experiencia sumamente fluida en los dispositivos de prueba del proyecto:
- **Oppo A38 (CPH2579):** 4GB RAM, Android 15, densidad 272 (perfil de gama de entrada/media).
- **Samsung Galaxy A55 (SM-A556E):** Android 16 (API 36), pantalla 120Hz.
- **Samsung Galaxy S22:** Pantalla Dynamic AMOLED 120Hz.

---

## 1. Prevención de Rebuilds Innecesarios

- **Constructores `const` Obligatorios:**
  - Todo widget estático o de diseño (decoraciones, textos fijos, separadores, iconos) debe llevar `const`.
  - Revisar con `flutter analyze` que no existan advertencias `prefer_const_constructors`.
- **Listas y Grillas Dinámicas:**
  - NUNCA usar `ListView(children: [...])` o `Column(children: list.map(...))` para colecciones que crecen indefinidamente (historial de gastos, mensajes de chat, eventos del calendario, diario).
  - Usar SIEMPRE `ListView.builder` o `CustomScrollView` con `SliverList` para permitir el reciclado de vistas en memoria.
- **Aislamiento de Renderizado (`RepaintBoundary`):**
  - Colocar `RepaintBoundary` alrededor de widgets con animaciones continuas o elementos visualmente pesados para evitar que repinten toda la pantalla (ej. loaders personalizados, calendarios interactivos).

---

## 2. Gestión de Ciclo de Vida y Fugas de Memoria

- **Liberación Estricta en `dispose()`:**
  - Cada `TextEditingController`, `ScrollController`, `TabController`, `AnimationController`, `FocusNode` y `StreamSubscription` creado en un `StatefulWidget` DEBE liberarse explícitamente en el método `dispose()`.
  ```dart
  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    _subscription?.cancel();
    super.dispose();
  }
  ```
- **Evitar `BuildContext` Asíncrono:**
  - Tras cualquier llamada `await ApiClient.request(...)`, verificar siempre `if (!mounted) return;` antes de manipular el estado (`setState`), mostrar `SnackBar` o navegar.

---

## 3. Optimización de Imágenes y Archivos Multimedia

- **Redimensionamiento en Memoria:**
  - Al cargar imágenes desde red (`Image.network`) o caché, especificar siempre `cacheWidth` o `cacheHeight` proporcionales a las dimensiones lógicas en pantalla. Cargar una imagen de 4000x3000px en un avatar de 48x48px satura la memoria del Oppo A38.
- **Archivos Adjuntos (Recibos médicos / Comprobantes de pensión):**
  - Comprimir fotos con `image_picker` usando `imageQuality: 85` y `maxWidth: 1920`.
  - No mantener bytes masivos en memoria: transmitirlos por stream o subida multiparte directa.

---

## 4. Procedimiento de Perfilado en Dispositivo

Para auditar el rendimiento en tu dispositivo conectado:
1. **Ejecutar en modo Profile:**
   ```powershell
   flutter run --profile -d RZCXB1WK7MR
   ```
2. **Abrir Flutter DevTools:**
   - Observar la pestaña **Performance** (Frame time < 16.6ms para 60fps, < 8.3ms para 120fps).
   - Observar la pestaña **Memory** durante transiciones entre Calendario, Gastos y Dashboard para descartar fugas acumulativas.
