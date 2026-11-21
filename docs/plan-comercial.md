# Plan comercial de CoParenting MX

Estado: propuesta comercial para CoParenting MX.
Los productos de suscripción están configurados en Google Play/RevenueCat. La
integración de anuncios fue cancelada; el plan Gratis se ofrece sin anuncios.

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
| Gratis | $0 | Sin IA; hasta 5 gastos al mes | Sin anuncios; integración publicitaria cancelada |
| Esencial mensual | $69/mes | 10 consultas por familia y mes | Sin anuncios |
| Esencial anual | $599/año | 10 consultas por familia y mes | Sin anuncios |
| Plus IA mensual | $119/mes | 40 consultas por familia y mes | Sin anuncios |
| Plus IA anual | $899/año | 40 consultas por familia y mes | Sin anuncios |

Esencial y Plus tienen prueba de 7 días (mensual y anual). Durante la prueba se
permiten hasta 10 consultas de IA por familia. Google Play determina la
elegibilidad para ofertas de prueba y administra el cobro y la cancelación. En
el copy orientado al usuario no se menciona el conteo de días: usar "Comienza
gratis" o "Pruébala gratis".

El precio anual Esencial equivale a $49.92/mes y ahorra $229 frente a doce pagos
mensuales de $69 (27.7%). El anual Plus IA equivale a $74.92/mes y ahorra $529
frente a doce pagos mensuales de $119 (37.0%). Tratar estos precios como precio
de lanzamiento y evaluar costos, conversión y retención antes de fijarlos
permanentemente.

## Diferenciación funcional

### Gratis

- Crear una familia e invitar al otro progenitor.
- Perfiles de hijos y coordinación básica.
- Calendario compartido y chat familiar básico.
- Avisos de cambio de turno para los dos progenitores, cancelación de un solo día de eventos repetidos, festivos por nombre o por años pares e impares, y régimen distinto por hijo.
- Hasta 5 gastos al mes.
- Sin acceso a IA.
- Gratis funciona sin anuncios.

### Esencial

- Todo lo incluido en Gratis, sin anuncios.
- Gastos, comprobantes y seguimiento de saldos.
- Diario familiar, archivos y reportes descargables.
- Información médica y escolar, acuerdos y funciones completas de organización.
- 10 consultas de IA por familia y mes.

### Plus

- Todo lo incluido en Esencial.
- 40 consultas de IA por familia y mes.
- Durante la prueba: máximo 10 consultas de IA.

Los límites de IA se aplican en el backend, no solo en el cliente. Las consultas
son por familia. Al agotarlas, las otras funciones del plan siguen disponibles;
la cuota se restablece al iniciar el siguiente mes calendario UTC.

## Prueba, conversión y cancelación

- Esencial: el usuario elige Esencial e inicia la oferta de 7 días en Google
  Play. Tras la prueba, se cobra $69 MXN/mes o $599 MXN/año si no cancela.
- Plus IA: oferta de 7 días; después, $119 MXN/mes o $899 MXN/año. Mostrar el
  cargo anual total de forma prominente, además de cualquier equivalente mensual.
- Antes de comprar, indicar duración, precio, periodicidad, renovación
  automática y cómo cancelar.
- Al cancelar o vencer, conservar acceso de lectura y exportación a información
  familiar existente según las reglas de retención y privacidad; no borrar ni
  ocultar datos médicos por una baja de pago.
- La suscripción y las cuotas se comparten a nivel de familia; no cobrar de
  nuevo al segundo progenitor.

## Publicidad

La integración de anuncios fue cancelada. El plan Gratis opera sin anuncios y
no se debe contratar, integrar ni promocionar un SDK publicitario como parte de
este lanzamiento. Si se reconsidera en el futuro, será una nueva decisión de
producto y requerirá revisión de privacidad, Google Play Data Safety,
consentimiento y ubicación de anuncios antes de cualquier integración.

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

- Anuncios: integración cancelada; Gratis permanece sin anuncios.
- Antes de cada campaña, volver a cotejar los precios, ofertas y cuotas del
  paywall con Google Play y RevenueCat.
- Mantener la política de privacidad y Data Safety alineadas con los proveedores
  realmente usados; no se agregará SDK de anuncios en esta etapa.
- Definir el tratamiento de cuotas de IA, cancelaciones y acceso de lectura en
  términos públicos.
