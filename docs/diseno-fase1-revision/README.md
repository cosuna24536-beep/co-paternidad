# Revision de Diseno Fase 1 (commit 429d603), 2026-12-02

A55 por Wi-Fi ADB, sesion reviewer@coparentingmx.test, APK debug.

## 1. Cambios de forma

| Cambio | Veredicto | Evidencia |
| :--- | :--- | :--- |
| Detalle de gasto como pantalla | Bien | Atras del sistema, gesto, X y Cerrar regresan (05). Adjuntar abre su hoja (18). Comprobante abre y regresa (13). Borrar con dialogo y borrado logico (15, 16). Crear gasto en 4 pasos (07-10). No habia accion "editar" antes ni ahora. Aprobar, Rechazar, Solicitar comprobante y Liquidar mi parte: solo codigo (todos los gastos son propios). |
| Detalle de evento (solo lectura) | Bien, con 1 correccion | Evento vigente y cancelado muestran lo mismo que la tarjeta mas la fecha (22, 25). Atras, gesto y flecha regresan. Hero entra y sale (23). El menu de la tarjeta sigue funcionando. |
| Perfil del hijo como ruta | Bien | Hero entra y sale (27, 28). Atras, gesto, tocar fuera y deslizar cierran. Ficha Medica abre desde la hoja. Se llega por la tarjeta del hijo (abajo en Inicio); los chips de arriba solo filtran. |

### Correccion aplicada
La tarjeta de evento (tocable desde la Fase 1) era para el lector de pantalla un nodo tocable sin nombre mas otro con el texto. Ahora es un solo boton con su texto y el menu queda aparte (`HeroDetailTarget`, `hero_transitions.dart`, `calendar_screen.dart`, 1 prueba nueva). Verificado en A55 (46, 47).

## 2. Puntos sin verificar

| Punto | Veredicto | Detalle |
| :--- | :--- | :--- |
| Check de liquidacion | No se pudo | "Tu debes" $0; "Liquidar" responde "No tienes saldo por liquidar" (17, 19). La API registra como pagador siempre al usuario en sesion, asi que el saldo por pagar solo lo genera el otro progenitor. Hace falta: desde la otra cuenta de la familia de prueba, un gasto 50/50 mayor a $2,550 (el neto actual a favor es $1,275), y luego liquidar en el A55. |
| Hero del comprobante | Verificado | Gasto de prueba Prueba_rev_f1 $1 con imagen generada; Hero ida y vuelta (13, 14). Borrado desde la app. |
| Texto 1.3 | Verificado, con defectos anteriores a la Fase 1 | Ver abajo (30-40). Detalle de gasto, detalle de evento y estados vacios sin cortes. |
| TalkBack | Parcial | Activado y con foco sobre la app (43, 44). Los toques por ADB no pasan por la exploracion tactil y el telefono estaba en silencio: no se escucho ni se recorrio. Etiquetas revisadas en el arbol de accesibilidad: barra, cabecera de Gastos, flechas del calendario, detalle y tarjetas tienen nombre; las ilustraciones no aparecen como nodos (decorativas). |

### Defectos con texto 1.3 (no son de la Fase 1, sin corregir)
- Calendario Mes: cada celda desborda 1.8 px (altura fija 56 en `custody_month_grid.dart`); "Tu"/"Go" recortados (34).
- Tareas: los filtros desbordan 31 px a la derecha (38).
- Textos truncados: "Familia" en la cabecera, titulos de las metricas de Inicio, "Edad sin registrar", "Regimen: Semana con cada uno", pestana "Liquidaciones".

## 3. Avisos de unslop-anything (sin corregir)

| Aviso | Veredicto | Evidencia |
| :--- | :--- | :--- |
| Iconos en cuadro (`dashboard_screen.dart` 1635, 1725, 1840, 1967) | Real, menor (estetico) | El patron existe; dos son estados poco frecuentes (error de carga, sin eventos). No estorba ninguna tarea. |
| Punto de color en Gastos (`expenses_screen.dart` ~2374) | Real, menor | Sin leyenda; en tema claro liquidado se ve coral y el dato ya esta en el texto ("Tu pagaste", "Pagado"). |
| Lista sin virtualizar (`expenses_screen.dart`) | Real, latente | El detector marca la linea 448 (dialogo de reporte); la lista principal tambien es `SingleChildScrollView` + `Column` (`_tabScroll`). La API limita a 100 filas. Con 5 gastos no se nota; no perfilado. |

## Observaciones fuera de alcance
- Notificacion local al registrar un gasto propio: "Tu registro: ..." (`notification_service.dart:247`).
- El comprobante en miniatura (`ReceiptHero`, anterior a la Fase 1) no tiene etiqueta para lector de pantalla.
- En el gasto de prueba se toco "Gasto privado", pero la lista mostro "Te deben $0.50" y salio la notificacion local; no se confirmo si el interruptor quedo activo. Pudo llegar aviso al otro progenitor de prueba. El archivo subido queda en el servidor.

## Estado final del telefono
App al frente, tema claro, fuente 0.8 (valor que tenia), TalkBack desactivado (su tutorial inicial quedo cerrado). Imagen de prueba borrada. La pestana de Chrome no se toco.

## Verificacion
`flutter analyze`: 0 issues. `flutter test`: 169/169. Sin push, AAB, Play Console, API ni cambios de colores.
