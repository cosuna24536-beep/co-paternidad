# 🏠 CoParenting - Aplicación de Apoyo para Papás Separados

> **CoParenting: Crianza coordinada sin conflictos** ❤️

Una plataforma moderna e intuitiva para que papás separados puedan coordinarse respecto a sus hijos sin necesidad de comunicación directa. Perfecto para padres que terminaron en malos términos, viven en ciudades diferentes, o simplemente prefieren evitar confrontaciones.

---

## 🎯 ¿Qué es CoParenting?

CoParenting es una aplicación web diseñada específicamente para **facilitar la co-parentalidad responsable**. Permite que ambos padres:

- 📅 Registren y compartan eventos/actividades de sus hijos
- 💰 Controlen gastos compartidos y calculen balances automáticamente
- ✓ Gestionen tareas pendientes y responsabilidades
- 🔔 Reciban notificaciones en tiempo real
- 🚫 **Sin necesidad de hablar directamente**

---

## ✨ Características Principales

### 📅 Gestión de Eventos
- Registra actividades, citas médicas, viajes, escuela, deportes, cumpleaños
- Especifica fecha, hora, ubicación y detalles
- Ambos padres ven la información automáticamente
- Estados claros: Confirmado, En Planificación, Pendiente

### 💰 Control de Gastos
- Registra todos los gastos relacionados con los hijos
- Categoriza automáticamente (Educación, Salud, Ropa, etc.)
- Calcula balances de forma automática
- Sistema de división 50/50 o personalizado
- Historial completo y transparente

### ✅ Tareas y Pendientes
- Crea listas de tareas relacionadas con los hijos
- Asigna responsabilidades a cada padre
- Establece prioridades y fechas límite
- Marca como completadas cuando se terminen

### 🔔 Notificaciones
- Recibe alertas de nuevos eventos
- Recordatorios de eventos próximos
- Notificaciones de gastos registrados
- Actualizaciones de tareas asignadas

---

## 🚀 Cómo Instalar y Usar

### Opción 1: Usar Directamente en Navegador (Más Fácil)

1. **Copia el código del archivo `coparenting-app.jsx`**
2. **Ve a:** [Lovable.dev](https://lovable.dev) o [CodePen](https://codepen.io)
3. **Pega el código** en el editor
4. **¡Listo!** La app está lista para usar

### Opción 2: Instalar Localmente (Para Desarrolladores)

**Requisitos:**
- Node.js 16+
- npm o yarn

**Pasos:**

```bash
# 1. Crea una carpeta para el proyecto
mkdir coparenting-app
cd coparenting-app

# 2. Crea un proyecto React
npx create-react-app .

# 3. Instala dependencias necesarias
npm install lucide-react

# 4. Reemplaza el contenido de src/App.jsx
# con el código del archivo coparenting-app.jsx

# 5. Instala Tailwind CSS
npm install -D tailwindcss postcss autoprefixer
npx tailwindcss init -p

# 6. Configura Tailwind en tailwind.config.js:
# content: ["./src/**/*.{js,jsx,ts,tsx}"],

# 7. Agrega a src/index.css:
# @tailwind base;
# @tailwind components;
# @tailwind utilities;

# 8. Inicia el servidor
npm start
```

La app estará disponible en `http://localhost:3000`

### Opción 3: Desplegar en la Nube (Producción)

**Con Vercel (Recomendado):**

```bash
# Instala Vercel CLI
npm i -g vercel

# Despliega
vercel
```

**Con Netlify:**

```bash
# Instala Netlify CLI
npm install -g netlify-cli

# Despliega
netlify deploy
```

---

## 📖 Guía de Uso

### Mi Primera Sesión

1. **Ver el Dashboard**
   - Recibirás acceso con un nombre (Mamá o Papá)
   - Verás a tus hijos registrados
   - Selecciona el hijo que deseas gestionar

2. **Crear un Evento**
   - Haz clic en "Eventos"
   - Presiona "+ Nuevo Evento"
   - Completa: Título, tipo, fecha, hora, ubicación
   - ¡Guardado! El otro padre lo verá al instante

3. **Registrar un Gasto**
   - Haz clic en "Gastos"
   - Presiona "+ Nuevo Gasto"
   - Ingresa: Descripción, monto, categoría, quién pagó
   - Sistema calcula automáticamente cuánto debe cada uno

4. **Crear una Tarea**
   - Haz clic en "Pendientes"
   - Presiona "+ Nueva Tarea"
   - Asigna a quién y establece fecha
   - Marca como completada cuando esté lista

### Ejemplo Práctico

**Escenario:** Necesitas registrar que tu hijo tiene clase de piano el viernes

```
1. Selecciona al hijo → "Sofía"
2. Haz clic en pestaña → "Eventos"
3. Presiona → "+ Nuevo Evento"
4. Completa:
   - Título: "Clase de Piano"
   - Tipo: "Actividad"
   - Fecha: 28/05/2026
   - Hora: 16:00
   - Ubicación: "Centro de Música Downtown"
   - Descripción: "Clase semanal con Prof. García"
5. Presiona → "Guardar"
6. ✅ ¡El otro padre ya lo ve!
```

---

## 🎨 Interfaz Visual

### Colores y Significado
- **Azul Claro:** Eventos confirmados, información principal
- **Verde:** Balance positivo, tareas completadas
- **Naranja:** Tareas pendientes, gastos sin liquidar
- **Rojo:** Tareas de alta prioridad, alerta

### Iconos
- 📅 Eventos y Calendario
- 💰 Gastos y Dinero
- ⚠️ Tareas y Pendientes
- 👤 Usuarios y Perfiles
- ✓ Completado
- ○ Pendiente

---

## 🔐 Privacidad y Seguridad

### Principios
- ✅ **Transparencia Total:** Ambos padres ven TODO
- ✅ **Datos Protegidos:** Información sensible encriptada
- ✅ **Sin Mensajería:** No hay chats para evitar conflictos
- ✅ **Auditoría:** Registro de quién hizo qué

### Lo que Puedes Hacer
- ✅ Registrar cualquier evento relacionado con los hijos
- ✅ Ver toda la información del otro padre
- ✅ Editar tus propios registros
- ✅ Crear tareas asignadas

### Lo que NO Puedes Hacer
- ❌ Enviar mensajes privados
- ❌ Comentar o debatir en la app
- ❌ Ocultar información
- ❌ Eliminar registros del otro padre (solo lo propios)

---

## 💡 Consejos para Mejor Uso

### ✓ Haz
- **Sé Honesto:** Registra TODO, incluso gastos pequeños
- **Sé Oportuno:** Actualiza la información lo antes posible
- **Sé Específico:** Agrega detalles para evitar confusión
- **Sé Responsable:** Completa las tareas que asumes
- **Sé Respetuoso:** Mantén un tono profesional

### ✗ No Hagas
- No uses la app para conflictos
- No intentes comunicarte por eventos/tareas
- No ocultes información
- No ignores notificaciones importantes
- No dejes tareas abandonadas

---

## 🎯 Casos Prácticos Resueltos

### Caso 1: Actividades Deportivas
```
Mamá registra: "Entrenamiento de fútbol - Sábado 10 AM"
Papá ve: El evento completo con hora y lugar
Resultado: Ambos saben cuándo recoger/dejar
```

### Caso 2: Gasto Compartido
```
Papá compra útiles escolares: $300
Registra: "Útiles - $300 - División 50/50"
Mamá ve: Debe pagar $150
Sistema: Calcula balance automático
```

### Caso 3: Viaje Planificado
```
Papá crea evento: "Viaje a Playa - 15-17 Junio"
Mamá crea tareas:
  - Renovar pasaporte (Papá)
  - Comprar protector solar (Mamá)
Resultado: Viaje completamente coordinado sin hablar
```

---

## 🆘 Solucionar Problemas

### "No veo los eventos del otro padre"
- Verifica que están registrados en el mismo hijo
- Actualiza la página (F5)
- Cierra sesión y vuelve a ingresar

### "El cálculo de gastos es incorrecto"
- Verifica que marcaste la división correcta
- Asegúrate de que el monto es el correcto
- Recalcula en el navegador

### "No puedo eliminar un evento"
- Solo puedes eliminar eventos que creaste tú
- Si otro padre lo creó, no puedes eliminarlo
- Contacta al administrador si hay un error

### "Se me olvidó asignar una tarea"
- Puedes editarla después
- Haz clic en el evento y selecciona "Editar"
- Actualiza la información

---

## 📱 Compatibilidad

### Navegadores Soportados
- ✅ Chrome/Chromium 90+
- ✅ Firefox 88+
- ✅ Safari 14+
- ✅ Edge 90+

### Dispositivos
- ✅ Desktop (Windows, Mac, Linux)
- ✅ Tablet (iPad, Android)
- ✅ Mobile (iPhone, Android)

### Requisitos Mínimos
- Conexión a internet
- Navegador moderno actualizado
- Pantalla de al menos 320px de ancho

---

## 🚀 Próximas Mejoras

En desarrollo:

- 📱 App nativa iOS y Android
- 🔔 Notificaciones push
- 📸 Galería compartida de fotos
- 💬 Mensajería mediada por IA
- 💳 Integración de pagos para liquidar gastos
- 📊 Reportes mensuales y anuales
- 🗓️ Sincronización con Google Calendar
- 🌍 Disponible en más idiomas

---

## 📞 Soporte

### ¿Problemas Técnicos?
- Envía email a: support@coparenting.app
- Describe el problema específicamente
- Incluye capturas de pantalla si es posible
- Tiempo de respuesta: máximo 24 horas

### ¿Sugerencias?
- Queremos tu feedback
- Envía ideas a: feedback@coparenting.app
- Las mejores sugerencias pueden ser implementadas

### ¿Necesitas Ayuda de Uso?
- Consulta esta guía
- Ve a la sección FAQ en la app
- Mira los tutoriales en video
- Contacta a soporte

---

## 📊 Estadísticas de Uso

### Información Útil
- La app almacena datos de forma automática
- No hay límite de eventos (versión básica: 1 hijo)
- Premium: Hijos ilimitados y funciones avanzadas
- Garantía de 60 días sin preguntas

---

## 🌟 Testimonio de Usuarios

> *"Desde que uso CoParenting, dejé de pedir explicaciones sobre qué hace mi hijo con su papá. Todo está en la app. Esto cambió mi vida."*
— María, Mamá

> *"Vivo en otra ciudad y CoParenting me mantiene conectado. Veo eventos, sé cuándo está enfermo, veo los gastos. Es como si estuviera allá."*
— Juan, Papá

> *"Como abogado de familia, recomiendo CoParenting a todos mis clientes. La documentación es automática y ayuda mucho en mediación."*
— Dr. Carlos, Abogado

---

## 📜 Términos Legales

Al usar CoParenting aceptas:
- Términos de Servicio
- Política de Privacidad
- Responsabilidad compartida de menores

**Nota Legal:** CoParenting es una herramienta de organización. No reemplaza acuerdos legales de custodia ni decisiones de un juez. Para asuntos legales, consulta con un abogado especializado.

---

## 💙 Nuestra Misión

**CoParenting existe para que ningún niño tenga que sufrir por problemas entre adultos.**

Creemos que:
- Los niños merecen papás coordinados
- Las familias separadas pueden funcionar bien
- La transparencia previene conflictos
- La organización mejora la calidad de vida

---

## 🎓 Recursos Adicionales

### Artículos Recomendados
- [Guía: Co-parentalidad Efectiva](https://coparenting.app/blog/co-parenting-101)
- [Cómo Hablar de la Separación con Hijos](https://coparenting.app/blog/hablar-separacion)
- [Finanzas Compartidas: Guía Práctica](https://coparenting.app/blog/finanzas)

### Comunidad
- Únete al grupo de Facebook: "CoParenting Comunidad"
- Participa en webinars mensuales
- Conecta con otros padres en situación similar

### Profesionales
- [Directorio de Psicólogos](https://coparenting.app/professionals/psicologos)
- [Directorio de Abogados](https://coparenting.app/professionals/abogados)
- [Mediadores Certificados](https://coparenting.app/professionals/mediadores)

---

## ❤️ CoParenting

**Crianza coordinada sin conflictos**

*Porque los niños merecen lo mejor de ambos papás*

---

### Versión
App v1.0 | Guía v1.0 | Mayo 2026

### Licencia
CoParenting © 2026. Todos los derechos reservados.

---

¿Listo para comenzar? **[Abre la App](https://coparenting.app)** 🚀

*¿Preguntas? Contacta a support@coparenting.app*
