# Registro de limpieza de datos de prueba

Fecha: 2026-10-16

Se vació la base de aplicación `coparenting` después de identificar registros de
QA: las siete suscripciones existentes tenían origen `prototype`, y varios
usuarios y familias contenían indicadores de prueba. No se conservaron nombres,
correos, identificadores ni credenciales en este registro.

Antes del reset había 9 usuarios, 7 familias, 8 membresías, 4 perfiles
infantiles, 7 suscripciones, 4 eventos, 3 gastos, 3 mensajes de chat, 5
publicaciones del diario, 4 invitaciones, 26 entradas de auditoría y registros
de salud/escuela. No había archivos familiares ni solicitudes de privacidad.

Se truncaron las 19 tablas de datos de la aplicación en una transacción,
reiniciando secuencias y conservando el esquema y las migraciones. Una consulta
independiente posterior confirmó cero filas en todas las tablas. El directorio
de uploads tenía cero archivos antes y después. La API confirmó `ok: true` y
`database: true` después del reset.

Este registro documenta el estado al momento de la limpieza; no garantiza que
la aplicación no genere nuevos registros de QA o usuarios después de esa fecha.
