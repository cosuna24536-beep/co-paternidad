# Capturas limpias para Google Play Store (v1.2.5+59)

- **Dispositivo**: Samsung Galaxy A55 (`SM-A556E`, `1080×2340`, USB `RZCXB1WK7MR`)
- **Build**: APK release `1.2.5+59` (`com.coparentingmx.app`, firmado con llave de subida, sin banner debug)
- **Configuración**: Tema claro (`Oceano`), escala de fuente `0.8`, TalkBack apagado, sesión de pruebas activa (`Mariana` / `Carlos`, hijos `Mateo` y `Sofia`)
- **Estado**: Versiones `*_app.png` regeneradas en la Fase 6c con nombres inventados (`Mariana` y `Carlos`, hijos `Mateo` y `Sofia`) y **subidas el 2026-12-02 a Google Play Store (`es-419`, `phoneScreenshots`, Edit ID `05024908459450309409`)** mediante [scripts/upload_play_store_screenshots.py](../../scripts/upload_play_store_screenshots.py). Verificadas por lectura de API (`Edit ID 10282126421280030794`) con SHA-256 idénticos; icono (`8799083096890178889`), gráfico destacado (`10780481406079429908`), textos, bundles y tracks intactos.
  - IDs en Play Console: `store_01` `9648690106544802929`, `store_02` `12116262307971281955`, `store_03` `11527065453752114806`, `store_04` `7264979290991657460`, `store_05` `2256165446060312091`, `store_06` `12310714869578941989`.

| Archivo | Pantalla | Qué muestra |
| :--- | :--- | :--- |
| `store_01_inicio_app.png` | Inicio | Saludo `Hola, Mariana`, filtro por hijos (`Todos`/`Mateo`/`Sofia`), tarjeta prioritaria `Hoy están con Carlos` (`Carlos → Tú`) con iniciales semanales `C`/`T` L–D, sección `Requiere tu atención` y barra flotante pill. |
| `store_02_calendario_app.png` | Calendario (Mes) | Pestaña `Mes` con vista mensual de diciembre 2026, días asignados (`Tú`/`Ca` — `Carlos`), marcadores `⇄` de entrega y leyenda inferior. |
| `store_03_gastos_app.png` | Gastos (Resumen) | Estado de cuenta del mes (`Saldo a tu favor $1,275`, `Carlos te debe`), desglose bidireccional (`Carlos te debe` / `Le debes a Carlos`), barra y gráfica de reparto `100% / 0%` y selector temporal `7D / 1M / 3M / 1A`. |
| `store_04_mensajes_app.png` | Mensajes | Encabezado `Hablemos con calma` con chips `Tono BIFF activo` e `Historial verificable`, acceso a `Asistente de redacción` y bandeja de `Chat Familiar · Carlos`. |
| `store_05_diario_app.png` | Diario Familiar | Cabecera ilustrada, acceso a `Nuevo Recuerdo`, `Resumen de hoy` con acciones rápidas (Comida, Sueño, Escuela, Juego, Ánimo, Hito) y línea de tiempo con recuerdo compartido por `Carlos` (`Hito` / `Mateo`). |
| `store_06_perfil_app.png` | Mi Perfil | Encuadre desplazado ligeramente bajo la cabecera `Mi Perfil` para ocultar el correo de pruebas; muestra `Seguridad y Acceso` (cambiar contraseña, dispositivos de confianza, recordatorio semanal), `Apariencia` (`Claro` / `Oscuro`) y `Cuenta` (aviso de privacidad, términos, soporte, cerrar sesión). |

## Versiones recortadas (solo la app, sin barras del sistema)

Por decisión de Cesar 2026-12-02 09:52, las capturas de la ficha no deben mostrar la barra superior (hora, notificaciones) ni la barra de navegación del celular. En la Fase 6c (2026-12-02 10:02) se regeneraron las 6 capturas recortadas (`*_app.png`) con los nombres `Mariana` y `Carlos`, recortando 100 px arriba (barra de estado) y 126 px abajo (barra de navegación) para quedar en `1080×2114`. La barra pill flotante de la app queda intacta porque es parte de la app. Las capturas originales sin recortar de la Fase 6b (`store_01_inicio.png` .. `store_06_perfil.png`) permanecen intactas.

| Archivo recortado (Fase 6c) | Original sin recortar (Fase 6b) |
| :--- | :--- |
| `store_01_inicio_app.png` | `store_01_inicio.png` |
| `store_02_calendario_app.png` | `store_02_calendario.png` |
| `store_03_gastos_app.png` | `store_03_gastos.png` |
| `store_04_mensajes_app.png` | `store_04_mensajes.png` |
| `store_05_diario_app.png` | `store_05_diario.png` |
| `store_06_perfil_app.png` | `store_06_perfil.png` |

**Para la ficha de Play Store usar las versiones `*_app.png`.** Verificado visualmente: sin hora, sin notificaciones, sin botones del sistema, sin `'Reviewer'` ni `'Google'`, y sin correo visible en Mi Perfil.
