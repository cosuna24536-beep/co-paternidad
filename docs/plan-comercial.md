# Plan comercial de CoParenting MX

Estado: propuesta comercial aprobada para preparar el siguiente lanzamiento.
Los anuncios y productos reales de Google Play/RevenueCat todavía requieren
configuración externa y revisión de privacidad antes de activarse.

## Posicionamiento

CoParenting MX ayuda a madres, padres y tutores a organizar la crianza entre dos
hogares en un solo espacio. La suscripción es familiar: el pagador invita al
otro progenitor sin que este tenga que comprar una segunda suscripción.

La promesa comercial es coordinación clara y acceso compartido a calendario,
gastos y datos familiares. Los reportes ayudan a organizar registros; no se debe
afirmar que tienen validez judicial automática ni que la IA reemplaza asesoría
legal, médica o terapéutica.

## Segmentos prioritarios

- Familias con hogares separados que coordinan calendarios, citas y gastos.
- Progenitores que necesitan compartir información escolar o médica.
- Profesionales de mediación, terapia y derecho familiar como posibles canales
  de recomendación, sin presentar la app como sustituto de sus servicios.

## Planes y precios para el lanzamiento

Precios en MXN por familia:

| Plan | Precio | IA | Anuncios |
| --- | ---: | --- | --- |
| Gratis | $0 | Sin IA | Anuncios discretos, no personalizados con datos familiares |
| Esencial | $69/mes | 10 consultas por familia y mes | Sin anuncios |
| Plus mensual | $139/mes | 25 consultas por familia y mes | Sin anuncios |
| Plus anual | $999/año | 25 consultas por familia y mes | Sin anuncios |

Esencial tiene prueba de 14 días. Plus mensual y anual tienen prueba de 10 días;
durante la prueba de Plus se permiten hasta 10 consultas de IA por familia.
Google Play determina la elegibilidad para ofertas de prueba y administra el
cobro y la cancelación.

El precio anual Plus equivale a $83.25/mes y ahorra $669 frente a doce pagos
mensuales de $139 (40.1%). Tratar $999/año como precio de lanzamiento y evaluar
costos, conversión y retención antes de fijarlo permanentemente.

## Diferenciación funcional

### Gratis

- Crear una familia e invitar al otro progenitor.
- Perfiles de hijos y coordinación básica.
- Calendario compartido y chat familiar básico.
- Sin acceso a IA.
- Anuncios solo en espacios generales de la app; nunca dentro de chats,
  expedientes médicos, gastos, documentos o pantallas de pago.

### Esencial

- Todo lo incluido en Gratis, sin anuncios.
- Gastos, comprobantes y seguimiento de saldos.
- Diario familiar, archivos y reportes descargables.
- Información médica y escolar, acuerdos y funciones completas de organización.
- 10 consultas de IA por familia y mes.

### Plus

- Todo lo incluido en Esencial.
- 25 consultas de IA por familia y mes.
- Durante la prueba de 10 días: máximo 10 consultas de IA.

Los límites de IA se aplican en el backend, no solo en el cliente. Las consultas
son por familia. Al agotarlas, las otras funciones del plan siguen disponibles;
la cuota se restablece al iniciar el siguiente mes calendario UTC.

## Prueba, conversión y cancelación

- Esencial: el usuario elige Esencial e inicia la oferta de 14 días en Google
  Play. Tras la prueba, se cobra $69 MXN/mes si no cancela.
- Plus mensual: oferta de 10 días; después, $139 MXN/mes.
- Plus anual: oferta de 10 días; después, $999 MXN/año. Mostrar el cargo anual
  total de forma prominente, además de cualquier equivalente mensual.
- Antes de comprar, indicar duración, precio, periodicidad, renovación
  automática y cómo cancelar.
- Al cancelar o vencer, conservar acceso de lectura y exportación a información
  familiar existente según las reglas de retención y privacidad; no borrar ni
  ocultar datos médicos por una baja de pago.
- La suscripción y las cuotas se comparten a nivel de familia; no cobrar de
  nuevo al segundo progenitor.

## Publicidad y privacidad

La publicidad forma parte de la propuesta del plan Gratis, pero el SDK y las
unidades de anuncios todavía no están integrados. Antes de activarlos:

- Elegir proveedor y crear unidades reales; no publicar IDs de prueba en
  producción.
- Actualizar política de privacidad, Google Play Data Safety y declaraciones
  de publicidad/seguimiento.
- Evaluar consentimiento y personalización para México y cualquier país donde
  se distribuya la app.
- No usar nombres de hijos, expedientes, mensajes, gastos ni otros datos de
  familia para segmentar anuncios.
- No mostrar anuncios en flujos sensibles, paywall, compra o cancelación.

Hasta completar esos requisitos, el plan Gratis funciona sin anuncios.

## Estrategia de lanzamiento

1. Cerrar el catálogo de productos y las ofertas en Google Play y RevenueCat.
2. Probar compra, prueba, cancelación, renovación, restauración y acceso del
   segundo adulto en el track interno.
3. Lanzar con el precio actual y una cohorte controlada; no cambiar precios
   basándose en unas pocas conversiones.
4. Captar usuarios con ASO en español de México, contenidos útiles de
   organización familiar y recomendaciones de profesionales.
5. Evaluar un programa de referidos y accesos patrocinados solo tras entender
   conversión y soporte.

## Métricas

- Registro → familia creada → segundo progenitor invitado/activo.
- Conversión de prueba a suscripción, separada por producto, canal y plan.
- Cancelación durante la prueba, bajas y reembolsos.
- Familias activas por semana y uso de calendario, gastos y archivos.
- Consultas de IA por familia, costo variable por plan y margen neto.
- Ingreso neto después de impuestos, comisión de tienda, reembolsos,
  infraestructura, soporte y costo de IA.

No hay todavía una estimación validada de demanda mexicana para esta app. Usar
los primeros datos de cohortes para confirmar disposición a pagar y retención;
las tarifas de competidores extranjeros solo son referencias, no una medición
directa del mercado local.

## Pendientes antes del lanzamiento

- Definir y desplegar anuncios reales para Gratis o decidir lanzar Gratis sin
  anuncios inicialmente.
- Configurar productos y ofertas: 14 días Esencial; 10 días Plus mensual y
  anual.
- Confirmar que los planes reales, el paywall, RevenueCat y Google Play muestran
  los mismos precios y términos.
- Hacer revisión de privacidad y Data Safety una vez elegido el SDK publicitario.
- Definir el tratamiento de cuotas de IA, cancelaciones y acceso de lectura en
  términos públicos.
