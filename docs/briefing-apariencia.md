# Briefing — CoParenting MX: función Apariencia (temas de color elegibles)

## Autorización
Cesar ordenó el 2026-11-19 crear una función de Apariencia para elegir entre varias paletas de colores en la app. Vale la autorización amplia del 2026-11-16 de continuar con todo lo que falta de CoParenting. NUNCA compiles AAB ni envíes nada a Play Console o a producción de Play Store. No cambies precios ni nada de RevenueCat. No rotes secretos ni imprimas valores de secretos en el log. No toques la suscripción de reviewer@coparentingmx.test. No escribas en la base de datos de producción. No toques los cambios sin commitear ajenos (.claude/skills/deploy-local/SKILL.md, .vscode/*).

## Contexto
Cesar dijo que el azul de producción le parece mucho azul, pero también decidió no imponer un recolor. La solución es que el usuario elija: el tema por defecto sigue siendo el azul de producción actual, y en Ajustes se puede cambiar. Las paletas ya están definidas y probadas en el preview de paletas (paletas-coparenting-mx): Producción, Menos azul, A Verde azulado, B Coral cálido, C Azul suave con neutros cálidos, cada una con su modo claro y oscuro.

## Objetivo
Nueva sección Apariencia en Ajustes donde se elige el tema de la app, con vista previa de cada paleta, y la elección se guarda y se aplica en toda la app.

## Pasos (en este orden, sin saltarte ninguno)
1. Lee el código de AppTheme y de Ajustes para entender cómo se aplican los colores hoy y dónde guardar la preferencia (almacenamiento local del teléfono).
2. Implementa los 5 temas con sus valores exactos:
   - Producción (por defecto, sin cambios para quien no toque nada): fondo oscuro #121316, tarjetas #1C1E22, elevado #252830, primario #3B82F6, azul profundo #1D4ED8, verde #22C55E, ámbar #D97706, texto #F9FAFB, tenue #9CA3AF.
   - Menos azul: azul #3B82F6 solo en el botón principal y en la pestaña activa; resto en neutros cálidos piedra, verde y ámbar. Modo claro: fondo crema cálido #FAF4E8, tarjetas #FFFDF8, texto #292524, tenue #8A7D6B, azul #2563EB solo en botón principal y pestaña activa, verde #16A34A, ámbar #B45309.
   - A Verde azulado: primario claro #0F766E, oscuro #2DD4BF, secundario #059669, acento #D97706, fondo #FAFAF9.
   - B Coral cálido: primario claro #E85D3D, oscuro #F97066, secundario #0D9488, acento #F59E0B, fondo #FFF7ED.
   - C Azul suave con neutros cálidos: primario claro #2563EB, oscuro #60A5FA, secundario #059669, acento #D97706, fondo #FAF7F2.
3. Sección Apariencia en Ajustes: lista de temas con vista previa (muestra de colores y nombre), más interruptor Claro/Oscuro. Al elegir un tema, toda la app cambia de inmediato y la elección persiste al cerrar y volver a abrir la app.
4. Respeta el ajuste de reducir movimiento que ya tiene la app. No toques precios, paywall, ni la lógica de gastos, calendario o mensajes.
5. Verifica en el Samsung A55 por Wi-Fi ADB (192.168.1.64:5555): cada tema aplicado en Inicio y en Ajustes, cambio inmediato, persistencia tras cerrar y reabrir la app, y modo claro y oscuro. Toma capturas con prefijo ap_.
6. Corre flutter analyze hasta dejarlo en 0 problemas y la suite de tests en verde; agrega tests para el cambio de tema y la persistencia.
7. Usa las skills relevantes instaladas que aporten al trabajo y la documentación ya producida en el proyecto. Si una skill clave no está instalada y es claramente mejor que trabajar sin ella, descárgala y configúrala desde su fuente oficial y anótala en el reporte. Trabaja con el menor consumo posible: una fase por corrida, tests dirigidos, reportes cortos en español. El teléfono de CoParenting es el Samsung A55. El Oppo A38 es de Diseñador, NO lo toques.

## Reporte
Actualiza collab/STATE.md y collab/LOG.md con lo hecho y commitea con prefijo [CC] y mensaje corto en español si los tocaste. NO hagas push. Reporte final corto en español al final del log: temas implementados, capturas, conteos de analyze y tests, y qué quedó pendiente.
