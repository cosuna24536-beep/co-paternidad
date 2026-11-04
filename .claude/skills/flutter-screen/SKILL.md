---
name: flutter-screen
description: Genera una nueva pantalla Flutter siguiendo las convenciones del proyecto CoParenting MX (screens/services/widgets/theme).
---

Antes de crear la pantalla, haz lo siguiente:

1. Lee `apps/mobile-flutter/lib/screens/` para identificar el patrón de una pantalla similar.
2. Lee `apps/mobile-flutter/lib/theme/` para usar los colores, tipografía y estilos del proyecto.
3. Verifica si la pantalla necesita un Service en `lib/services/` y si ya existe uno reutilizable.
4. Revisa `apps/mobile-flutter/lib/app_features.dart` para registrar la ruta si aplica.

Convenciones del proyecto:
- Nombre de archivo: `snake_case_screen.dart` dentro de `lib/screens/`
- Widget raíz: `StatefulWidget` si tiene estado local, o el patrón que usen las pantallas existentes
- Importar siempre los colores desde `lib/theme/` — nunca hardcodear hex en la pantalla
- Si la pantalla consume la API: crear `lib/services/nombre_service.dart` con método `async`
- Navbar inferior ya está en el layout raíz — no la incluir en cada pantalla

Al terminar, confirma al usuario:
- Archivo creado: `lib/screens/<nombre>_screen.dart`
- Service creado (si aplica): `lib/services/<nombre>_service.dart`
- Ruta registrada en `app_features.dart`: sí/no
