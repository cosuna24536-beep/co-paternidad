# Notificaciones: disparador del permiso (recomendacion, sin cambio de comportamiento)

Estado: el permiso NO se pide en `NotificationService.init`; lo pide `NotificationPriming.maybeShow` tras el primer gasto o primer evento (una vez, nunca en demo ni si ya esta permitido). Se mantiene tal cual.

Donde: `lib/services/notification_priming.dart` (hoja "Te avisamos solo de intercambios y gastos por confirmar"); llamadas tras guardar el primer gasto/evento.

Por que: pedir tras un primer valor real (algo que el otro progenitor debe confirmar) da contexto claro y evita el rechazo en frio al abrir la app; Android 13+ solo permite un prompt sistema util antes del bloqueo.

Metrica a vigilar (Firebase/Analytics): tasa de aceptacion del permiso tras la hoja; % de usuarios que nunca llegan al primer gasto/evento (sin push); retraso mediano instalacion a permiso; entregas de push por intercambio/gasto. Si la aceptacion < ~40% o muchos nunca llegan al disparador, evaluar un segundo disparador (p. ej. tras invitar al otro progenitor) sin tocar el actual.
