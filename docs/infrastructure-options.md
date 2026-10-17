# CoParenting MX — Infraestructura actual

Última revisión: 16 de octubre de 2026.

Este documento describe la arquitectura vigente observada en el repositorio y
los servicios configurados. No uses la propuesta Firebase de versiones
anteriores como guía de despliegue.

## Arquitectura vigente

| Componente | Servicio actual | Responsabilidad |
| --- | --- | --- |
| Aplicación móvil Android | Flutter, `apps/mobile-flutter` | Cliente móvil y Google Play Billing mediante RevenueCat. |
| API | Node.js/Fastify, `apps/api` | Autenticación, familias, módulos de la app, cuotas y webhook de RevenueCat. |
| Base de datos | PostgreSQL en servidor autoadministrado con Docker | Datos de cuenta, familia, actividad y suscripciones. |
| Archivos de usuario | Volumen privado del servidor autoadministrado | Fotos, documentos y comprobantes cargados por integrantes adultos. |
| Suscripciones | Google Play Billing + RevenueCat | Compra nativa, estado de suscripción y entitlements. |
| IA | Groq Cloud AI (`qwen/qwen3.8-27b`), por medio de la API OpenAI-compatible | Procesamiento de mensajes que el usuario envía voluntariamente al asistente. |
| Páginas legales | Firebase Hosting | Política de privacidad, términos, soporte y solicitudes de eliminación. |

## Límites de pago

Las suscripciones que desbloquean funciones digitales en Android se venden
mediante Google Play Billing y se sincronizan con RevenueCat. No enlazar Stripe,
Openpay ni otro pago externo para desbloquear `essential_access` o `plus_access`.

## Servicios que no forman parte del backend actual

- Firebase Auth, Firestore, Cloud Storage y Cloud Functions no almacenan ni
  procesan los datos de familia de la app Flutter actual.
- Supabase no es el backend vigente.
- Stripe y Openpay no procesan las suscripciones móviles configuradas para
  Google Play.
- No se versiona código Expo/EAS para la app móvil actual.

Si cambia cualquiera de estos límites, actualiza primero el aviso de privacidad,
Seguridad de los datos de Play Console y la documentación de despliegue.
