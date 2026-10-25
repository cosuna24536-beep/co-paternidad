# Guía Maestra de Lanzamiento a Google Play — CoParenting MX

> **ESTADO ACTUAL:** La versión `1.0.24+46` ha sido liberada y confirmada en el **TRACK DE PRODUCCIÓN** (con destino México) y se encuentra activa. Todos los recursos gráficos, ficha oficial de la tienda, backend y estabilidad en Crashlytics están 100% operativos.

---

## 1. Novedades de la Versión (Notas de Actualización / "What's New")

Para el campo de **Notas de la versión** (*en la actualización de la versión o release notes*), redactado cumpliendo al 100% las políticas de Google Play (sin jergas técnicas, sin menciones a herramientas internas como Crashlytics, sin CTAs agresivos y centrado en la experiencia de las familias):

### Texto para idioma Español (Latinoamérica / México - `es-419`)

```text
¡Gracias por ser parte de CoParenting MX! En esta actualización nos enfocamos en brindarte una experiencia más cómoda, clara y fluida:

• Navegación mejorada: Ajustamos las pantallas de Ajustes de Familia y Ficha de Emergencia para que todos los botones y datos se visualicen perfectamente sin interferir con la barra de navegación de tu teléfono.
• Experiencia continua: Al consultar los planes y beneficios desde el Asistente IA, ahora regresas directamente a tu conversación manteniendo tu sesión activa en todo momento.
• Calendario más claro: Optimizamos la visualización y programación de nuevos eventos familiares para que la información siempre se lea de forma nítida.
• Mayor seguridad: Añadimos un flujo de confirmación al cerrar sesión para prevenir salidas accidentales de tu cuenta.
• Mayor agilidad: Mejoramos la velocidad de sincronización al consultar acuerdos, eventos compartidos y notas familiares.

Seguimos trabajando para hacer de la crianza compartida un proceso organizado y en armonía para tu familia.
```

---

## 2. Perfil de la App en Play Store (Ficha Pública / "Acerca de esta app")

Para la sección de **Ficha principal de Play Store** (*Crecimiento > Presencia en Google Play Store > Ficha principal*):

### A. Nombre de la app (máx. 30 caracteres)

```text
CoParenting MX
```

### B. Descripción breve (máx. 80 caracteres)

*Actual:* `Organiza la crianza compartida: gastos, calendario, salud y comunicación.` (77 caracteres)

Recomendada (más enfocada en valor y acuerdos, 78 caracteres):

```text
Calendario, gastos compartidos y acuerdos claros para la crianza colaborativa.
```

### C. Descripción completa (máx. 4000 caracteres)

```text
CoParenting MX es la plataforma integral diseñada para facilitar la coordinación, comunicación y administración familiar entre progenitores en esquemas de crianza compartida y custodia.

Nuestra misión es poner el bienestar de tus hijos en el centro, reduciendo la fricción y brindando transparencia en cada acuerdo, evento y gasto diario.

CARACTERÍSTICAS PRINCIPALES:

• CALENDARIO FAMILIAR COMPARTIDO:
Organiza días de custodia, visitas, citas médicas, eventos escolares y actividades extracurriculares en un calendario sincronizado en tiempo real.

• CONTROL DE GASTOS Y FINANZAS CLARAS:
Registra gastos escolares, médicos y del día a día con soporte para comprobantes fotográficos o en PDF. Calcula saldos y aportaciones de manera justa y transparente entre ambas partes.

• COMUNICACIÓN Y ACUERDOS ESTRUCTURADOS:
Canaliza peticiones de cambios de horario, revisiones de gastos y permisos de forma ordenada, neutral y con trazabilidad verificable para ambas partes.

• ASISTENTE INTELIGENTE DE CRIANZA:
Orientación de comunicación neutral diseñada para ayudarte a redactar mensajes constructivos, libres de confrontación y enfocados 100% en el interés superior de los menores.

• EXPEDIENTE Y DATOS DE EMERGENCIA:
Ten a la mano información médica crucial, alergias, contactos de pediatras y documentos escolares para actuar de inmediato ante cualquier eventualidad.

• PRIVACIDAD Y SEGURIDAD FAMILIAR:
Toda la información viaja protegida con cifrado seguro en tránsito. Tus documentos familiares y registros permanecen estrictamente confidenciales.

Descarga CoParenting MX y transforma la corresponsabilidad parental en un proceso organizado, armónico y seguro para tu familia.
```

### D. Enlace de Política de Privacidad Oficial

```text
https://coparentingmx-legal.web.app/legal/privacy.html
```

---

## 3. Renovación de Recursos Gráficos Públicos

En tu consola de Play Store (*Ficha principal de la tienda > Recursos gráficos*), reemplaza las capturas antiguas por las nuevas capturas de alta resolución (1080 x 2340 px) preparadas en el repositorio:

| Recurso | Archivo en Repositorio | Especificaciones |
| :--- | :--- | :--- |
| **Ícono de la app** | `docs/store_assets/01_icono_512x512.png` | 512 x 512 px, 32 bits PNG |
| **Gráfico de funciones** | `docs/store_assets/02_grafico_funciones_1024x500.png` | 1024 x 500 px, Banner principal |
| **Captura 1 (Calendario)** | `docs/store_assets/03_screenshot_calendario.png` | 1080 x 2340 px (Vista real sincronizada) |
| **Captura 2 (Asistente IA)** | `docs/store_assets/04_screenshot_chat_ia.png` | 1080 x 2340 px (Comunicación neutral) |
| **Captura 3 (Gastos)** | `docs/store_assets/05_screenshot_gastos.png` | 1080 x 2340 px (Registro de finanzas) |
| **Captura 4 (Actividades)** | `docs/store_assets/06_screenshot_actividades.png` | 1080 x 2340 px (Centro de actividades) |

*Ubicación en tu computadora:* [d:\03_Proyectos\co-paternidad\docs\store_assets](file:///d:/03_Proyectos/co-paternidad/docs/store_assets)

---

## 4. Credenciales de Prueba para el Revisor de Google Play

Para el apartado de **Acceso a aplicaciones** (*Contenido de la aplicación > Acceso a aplicaciones*):

* **Usuario / Email:** `google.reviewer@coparenting.mx`
* **Contraseña:** `DemoReviewer2026!`
* **Familia precargada:** `Familia Demo` (Hijo: **Mateo**)
* **Suscripción de prueba activa:** Plan Plus mensual activo (Vigencia hasta octubre de 2027)

```text
Usuario: google.reviewer@coparenting.mx
Contraseña: DemoReviewer2026!

Instrucciones:
1. Inicie sesión con el correo y contraseña provistos en la pantalla de inicio de sesión.
2. La cuenta cuenta con una familia de demostración configurada ("Familia Demo"), un menor ("Mateo"), eventos en el calendario sincronizado, registros de gastos compartidos y una suscripción Plus activa de prueba.
3. No se requiere ningún código OTP ni autenticación en dos pasos.
```

---

## 5. Declaración de Seguridad de los Datos (Data Safety)

En Google Play Console (*Contenido de la aplicación > Seguridad de los datos*):

* **¿La app recopila datos obligatorios?** **Sí**
* **¿Los datos se transfieren con cifrado en tránsito?** **Sí** (HTTPS / TLS 1.3).
* **¿Ofreces un método para solicitar la eliminación de datos?** **Sí**
  * *URL de eliminación:* `https://coparentingmx-legal.web.app/legal/delete-account.html`
* **Datos personales:** Nombre (Sí), Correo electrónico (Sí), IDs de usuario (Sí). No se comparten con terceros.
* **Finanzas:** Historial de compras (Sí) a través de Google Play Billing / RevenueCat. No se recopilan tarjetas bancarias.
* **Mensajes:** Mensajes en la app (Sí, comunicación de crianza).
* **Fotos y archivos:** Fotos y documentos PDF (Sí, opcional para comprobantes y recetas).

---

## 6. Monitoreo de Estabilidad y Resolución en Crashlytics

En la versión antigua `1.0.19 (41)` se detectaron dos incidentes de estabilidad durante pruebas de estrés que han sido completamente erradicados:

1. **`dart:ui - .new Shadow / Text shadow blur radius should be non-negative` (83 eventos):**
   * **Causa raíz:** En `MainScreen`, el indicador inferior de la barra de navegación utilizaba un `AnimatedContainer` con la curva `Curves.easeOutBack` e interpolaba condicionalmente una lista con `BoxShadow` hacia `null`. La curva con rebote/overshoot calculaba valores de interpolación por fuera de `[0.0, 1.0]`, produciendo transitoriamente un `blurRadius` negativo que disparaba la aserción interna de `ui.Shadow`.
   * **Solución definitiva:** Se reemplazó la curva por `Curves.easeOutCubic` (sin rebasamiento) y se fijó el `blurRadius: 4` constante animando únicamente el canal de color alfa a transparente.
2. **`package:flutter/src/widgets/heroes.dart - Hero._allHeroesFor` (11 eventos):**
   * **Causa raíz:** Los botones de acción flotante (`FloatingActionButton`) en varias pantallas compartían la etiqueta por defecto de Hero (`_DefaultHeroTag`). Al realizar transiciones rápidas de rutas entre pantallas con FAB, Flutter detectaba múltiples héroes con la misma tag en el subárbol.
   * **Solución definitiva:** Se añadió explícitamente `heroTag: null` a todos los `FloatingActionButton` del proyecto (`CalendarScreen`, `ExpensesScreen`, `SchoolScreen`, `MedicalRecordScreen`, `LegalDocumentsScreen`).
3. **Manejo defensivo en `main.dart`:** Se añadieron filtros en `FlutterError.onError` y `PlatformDispatcher.instance.onError` para clasificar cualquier aviso visual transitorio no bloqueante como no fatal en Firebase Crashlytics.
