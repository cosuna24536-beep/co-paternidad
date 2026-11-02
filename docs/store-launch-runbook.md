# CoParenting MX — Lanzamiento móvil actual

## Fuente de verdad

- Android/iOS actuales: Flutter en `apps/mobile-flutter`.
- Play Console: paquete `com.coparentingmx.app`.
- Suscripciones: Google Play Billing integrado mediante RevenueCat; productos
  `essential_monthly`, `plus_ia_monthly` y `plus_ia_yearly`.
- Backend móvil: API Node.js/Fastify y PostgreSQL en Docker autoadministrado,
  definido en `deploy/selfhost/`.
- Legal/soporte público: Firebase Hosting en
  `https://coparentingmx-legal.web.app/`.
- No hay código de la implementación Expo anterior rastreado por Git; el AAB y
  el proceso Android actuales usan `apps/mobile-flutter`.

## Planes confirmados

| Plan | Precio | Prueba | IA | Entitlements |
| --- | ---: | ---: | ---: | --- |
| Gratis | $0 | Sin prueba | Sin IA, sin anuncios | Ninguno |
| Esencial mensual | $69 MXN/mes | 14 días | 10 consultas/mes | `essential_access` |
| Plus mensual | $139 MXN/mes | 10 días | 25 consultas/mes; máximo 10 en prueba | `essential_access`, `ai_access` |
| Plus anual | $999 MXN/año | 10 días | 25 consultas/mes; máximo 10 en prueba | `essential_access`, `ai_access` |

Las funciones Esencial están disponibles durante su prueba y suscripción; la
IA limitada es parte de Esencial. Gratis permanece sin IA. Si la cuota de IA
se agota, las demás funciones permitidas continúan disponibles hasta renovar.

## Pendientes de Play Console

- Completar y revisar la ficha de Play y los formularios de políticas.
- Seguridad de los datos está completado; se guardó un borrador que agrega
  Estadísticas al historial de compras de RevenueCat. Falta revisar
  integraciones activas en el dashboard y confirmar los roles de proveedores
  antes de enviar cualquier declaración a revisión.
- Contacto público de la ficha ya actualizado a C&A Solutions: correo
  `contacto@caalisolutions.com`, WhatsApp de negocio y
  `https://caalisolutions.com/`. La página de soporte de la app permanece en
  `https://coparentingmx-legal.web.app/legal/support.html`.
- Play Console tiene pendiente de enviar a revisión la URL final de privacidad,
  Seguridad de los datos y la pausa del segmento Alpha. No enviar esos cambios
  hasta completar la prueba interna y la revisión de proveedores.
- No se usarán pruebas cerradas. El segmento Alpha `1.0.4 (25)` quedó pausado
  como cambio pendiente (aún no enviado); interna muestra `1.0.6 (27)`. El AAB
  local `1.0.9+31` no aparece entre los paquetes subidos. Una vez resueltos los
  pendientes, probar el AAB actualizado en interna.
- Producción está inactiva con 0/5 tareas y queda para el final. No crear ni
  enviar un lanzamiento de producción durante la validación interna.
- El aviso público ya identifica al responsable legal y el domicilio, sin RFC.
  Hacer revisión legal del aviso completo antes del envío a revisión.
- Confirmar el microdepósito/cuenta bancaria cuando se refleje.
- La revisión de la ficha no requiere recompilar el AAB por sí sola. Mantener
  el AAB actual sin cambios hasta confirmar los pendientes y si hace falta una
  nueva versión.

## Validación antes de una futura actualización de AAB

1. Revisar los cambios pendientes y definir explícitamente si requieren cambio
   del binario Flutter.
2. Probar login, alta/configuración de familia, permisos por integrante,
   calendario, gastos, mensajes, documentos y eliminación/exportación.
3. Verificar compras y restauración en licencia/sandbox; confirmar entitlements
   y cuota de IA en backend y app.
4. Cotejar privacidad y formularios de Play con el binario instalado y servicios
   realmente usados. El backend actual es API Node/PostgreSQL en un servidor
   autoadministrado; Firebase Hosting sirve las páginas legales, no los datos de
   la app.
5. Solo tras esa revisión, decidir si compilar y subir una nueva versión.

## Flujo móvil vigente

Los checklists y guías de Expo/EAS se retiraron del repositorio porque no hay
código Expo rastreado. Usa únicamente los comandos Flutter documentados arriba
para preparar el release Android vigente.
