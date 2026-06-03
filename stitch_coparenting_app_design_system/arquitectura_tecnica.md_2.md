# 🏗️ CoParenting - Arquitectura Técnica y Plan de Implementación

## 📐 Arquitectura General

### Stack Tecnológico Recomendado

```
Frontend:
├── React 18+
├── Tailwind CSS
├── Lucide React (iconos)
└── React Router (navegación)

Backend:
├── Node.js + Express
├── Base de datos: PostgreSQL o MongoDB
├── Autenticación: JWT + Firebase Auth
└── APIs REST

Infraestructura:
├── Hosting: AWS, Google Cloud o Vercel
├── Base de datos: Supabase o Firebase
└── CDN: Cloudflare
```

---

## 🗄️ Estructura de Base de Datos

### Tablas/Colecciones Principales

#### **Usuarios**
```json
{
  "userId": "uuid",
  "email": "papa@email.com",
  "fullName": "Juan García",
  "role": "padre", // padre, madre
  "profilePhoto": "url",
  "phone": "+1234567890",
  "address": "Calle Principal 123",
  "createdAt": "2026-05-20",
  "isVerified": true
}
```

#### **Hijos**
```json
{
  "childId": "uuid",
  "userId1": "uuid", // Mamá
  "userId2": "uuid", // Papá
  "name": "Sofía",
  "dateOfBirth": "2018-03-15",
  "photo": "url",
  "documentNumber": "123456789",
  "bloodType": "O+",
  "allergies": ["Maní"],
  "medicalHistory": "texto",
  "createdAt": "2026-01-01"
}
```

#### **Eventos**
```json
{
  "eventId": "uuid",
  "childId": "uuid",
  "createdBy": "userId",
  "title": "Clase de Piano",
  "type": "activity", // activity, medical, school, trip, birthday, sports
  "date": "2026-05-28",
  "endDate": "2026-05-28", // opcional para eventos multiday
  "time": "16:00",
  "location": "Centro de Música Downtown",
  "description": "Clase semanal con Prof. García",
  "status": "confirmed", // confirmed, planning, pending, cancelled
  "budget": 0, // para viajes
  "category": "educación",
  "attendees": ["userId1", "userId2"],
  "reminders": [3600000], // en ms antes del evento
  "notes": "texto adicional",
  "attachments": ["url1", "url2"],
  "createdAt": "2026-05-20",
  "updatedAt": "2026-05-20"
}
```

#### **Gastos**
```json
{
  "expenseId": "uuid",
  "childId": "uuid",
  "paidBy": "userId",
  "description": "Uniformes escolares",
  "amount": 450,
  "currency": "USD",
  "category": "educación", // educación, salud, transporte, alimentación, ropa, entretenimiento, otro
  "date": "2026-05-20",
  "splitType": "equal", // equal, custom, full
  "splitDetails": {
    "userId1": 225,
    "userId2": 225
  },
  "status": "pending", // pending, settled, disputed
  "paymentMethod": "tarjeta",
  "receipt": "url",
  "notes": "texto",
  "createdAt": "2026-05-20",
  "updatedAt": "2026-05-20"
}
```

#### **Tareas**
```json
{
  "taskId": "uuid",
  "childId": "uuid",
  "createdBy": "userId",
  "description": "Renovar pasaporte",
  "assignedTo": "userId",
  "dueDate": "2026-06-10",
  "priority": "high", // high, medium, low
  "category": "trámites",
  "status": "pending", // pending, in_progress, completed, cancelled
  "notes": "Para viaje a playa",
  "checklist": [
    { "item": "Foto actualizada", "completed": true },
    { "item": "Partida de nacimiento", "completed": false }
  ],
  "createdAt": "2026-05-20",
  "completedAt": null
}
```

#### **Balance y Transacciones**
```json
{
  "transactionId": "uuid",
  "childId": "uuid",
  "from": "userId", // quién debe
  "to": "userId", // a quién
  "amount": 225,
  "currency": "USD",
  "reason": "División de gasto: Uniformes escolares",
  "status": "pending", // pending, confirmed, settled
  "date": "2026-05-20",
  "dueDate": "2026-06-30",
  "paymentProof": "url",
  "createdAt": "2026-05-20"
}
```

#### **Notificaciones**
```json
{
  "notificationId": "uuid",
  "userId": "uuid",
  "type": "evento_nuevo", // evento_nuevo, evento_proximidad, gasto_registrado, tarea_asignada, tarea_completada, balance_cambio
  "title": "Nuevo evento registrado",
  "message": "Sofía tiene clase de piano mañana a las 4 PM",
  "related": {
    "objectId": "eventId",
    "objectType": "event"
  },
  "read": false,
  "createdAt": "2026-05-20"
}
```

---

## 🔐 Sistema de Autenticación

### Flujo de Login
```
1. Usuario ingresa email/password
2. Validación contra BD (con hash bcrypt)
3. Generación JWT token
4. Almacenamiento seguro del token (httpOnly cookie)
5. Acceso a datos solo de sus hijos
```

### Seguridad y Permisos
```
- Cada padre solo ve información de hijos que tiene custodia
- Los tokens expiran en 24 horas (refresh cada 12)
- Logs de auditoría de todos los cambios
- Verificación de 2FA opcional
- Recuperación de contraseña con email verification
```

---

## 📡 API REST Endpoints

### Autenticación
```
POST   /api/auth/register          → Crear cuenta
POST   /api/auth/login              → Ingresar sesión
POST   /api/auth/logout             → Cerrar sesión
POST   /api/auth/refresh-token      → Renovar token
POST   /api/auth/forgot-password    → Recuperar contraseña
```

### Usuarios
```
GET    /api/users/profile           → Perfil actual
PUT    /api/users/profile           → Actualizar perfil
PUT    /api/users/settings          → Preferencias
GET    /api/users/preferences       → Obtener preferencias
```

### Hijos
```
GET    /api/children                → Listar mis hijos
POST   /api/children                → Agregar hijo
GET    /api/children/:childId       → Detalle del hijo
PUT    /api/children/:childId       → Actualizar hijo
DELETE /api/children/:childId       → Eliminar hijo
GET    /api/children/:childId/summary → Resumen del hijo
```

### Eventos
```
GET    /api/events?childId=...      → Listar eventos
POST   /api/events                  → Crear evento
GET    /api/events/:eventId         → Detalle del evento
PUT    /api/events/:eventId         → Actualizar evento
DELETE /api/events/:eventId         → Eliminar evento
GET    /api/events/upcoming         → Próximos eventos
PUT    /api/events/:eventId/status  → Cambiar estado
```

### Gastos
```
GET    /api/expenses?childId=...    → Listar gastos
POST   /api/expenses                → Registrar gasto
GET    /api/expenses/:expenseId     → Detalle del gasto
PUT    /api/expenses/:expenseId     → Actualizar gasto
DELETE /api/expenses/:expenseId     → Eliminar gasto
GET    /api/expenses/summary        → Resumen de gastos
GET    /api/balance?childId=...     → Balance actual
```

### Tareas
```
GET    /api/tasks?childId=...       → Listar tareas
POST   /api/tasks                   → Crear tarea
GET    /api/tasks/:taskId           → Detalle de la tarea
PUT    /api/tasks/:taskId           → Actualizar tarea
DELETE /api/tasks/:taskId           → Eliminar tarea
PUT    /api/tasks/:taskId/toggle    → Marcar completada
```

### Notificaciones
```
GET    /api/notifications           → Listar notificaciones
PUT    /api/notifications/:id/read  → Marcar como leída
DELETE /api/notifications/:id       → Eliminar notificación
PUT    /api/settings/notifications  → Preferencias de notificaciones
```

---

## 🔔 Sistema de Notificaciones

### Eventos que Generan Notificaciones

1. **Evento Creado/Modificado**
   - Enviar a: ambos padres
   - Tipo: Email + Push
   - Contenido: Detalles del evento

2. **Gasto Registrado**
   - Enviar a: ambos padres
   - Tipo: Email + Push
   - Contenido: Monto, categoría, estado de división

3. **Tarea Asignada**
   - Enviar a: padre asignado
   - Tipo: Email + Push
   - Contenido: Descripción y fecha límite

4. **Tarea Completada**
   - Enviar a: ambos padres
   - Tipo: Notificación en app
   - Contenido: "La tarea X fue completada"

5. **Próximo Evento (24h)**
   - Enviar a: ambos padres
   - Tipo: Push
   - Contenido: Recordatorio del evento

6. **Balance Cambia**
   - Enviar a: ambos padres
   - Tipo: Notificación en app
   - Contenido: Nuevo balance de gastos

---

## 🛡️ Seguridad y Privacidad

### Protección de Datos
- Encriptación SSL/TLS en tránsito
- Hash bcrypt para contraseñas
- Encriptación de datos sensibles en reposo
- GDPR compliant
- Backups automáticos diarios

### Control de Acceso
- Autenticación requerida para todo
- Autorización basada en relación (padre del hijo)
- Auditoría de accesos
- Logs de cambios

### Prevención de Conflictos
- No permitir mensajería directa
- No permitir comentarios/debates
- Validación de datos antes de guardar
- Moderación automática de contenido

---

## 📱 Responsive Design

### Breakpoints
```
Mobile:   < 640px   (default styling)
Tablet:   640px-1024px (medium screens)
Desktop:  > 1024px  (large screens)
```

### Optimizaciones
- Imágenes responsivas
- Tipografía escalable
- Toques amplios para móvil
- Navegación optimizada para pantallas pequeñas
- Offline-first cuando sea posible

---

## ⚡ Performance

### Optimizaciones
- Lazy loading de imágenes
- Code splitting en React
- Caché de cliente (Service Workers)
- Compresión gzip
- Minificación de assets
- CDN para assets estáticos

### Métricas Objetivo
- First Contentful Paint < 1.5s
- Largest Contentful Paint < 2.5s
- Cumulative Layout Shift < 0.1
- Time to Interactive < 3.5s

---

## 🧪 Testing

### Estrategia de Testing
```
Unit Tests (Jest)
├── Funciones auxiliares
├── Validaciones
└── Lógica de cálculos

Component Tests (React Testing Library)
├── Eventos
├── Gastos
└── Tareas

Integration Tests (Cypress)
├── Flujo completo de usuario
├── Interacciones complejas
└── Sincronización de datos

E2E Tests
├── Registro y login
├── CRUD operations
└── Balance de gastos
```

---

## 📊 Analytics e Insights

### Métricas a Rastrear
- Usuarios activos diarios
- Tasa de retención
- Evento promedio por niño por mes
- Gasto promedio por categoría
- Tiempo promedio de liquidación

### Dashboard Admin
- Estadísticas de uso
- Reportes de issues
- Performance metrics
- Feedback de usuarios

---

## 🚀 Plan de Implementación

### Fase 1: MVP (4-6 semanas)
- ✅ Autenticación básica
- ✅ CRUD de eventos
- ✅ CRUD de gastos
- ✅ CRUD de tareas
- ✅ Balance de gastos
- ✅ Interfaz funcional
- ✅ Responsive design

### Fase 2: Mejoras (4-6 semanas)
- 📱 App nativa (React Native)
- 🔔 Notificaciones push
- 📸 Galería de fotos
- 📊 Reportes mensuales
- 🗓️ Sincronización de calendario
- ⚙️ Panel de configuración

### Fase 3: Premium (6-8 semanas)
- 💳 Integración de pagos
- 📝 Documentos legales
- 👨‍👩‍👧 Perfiles adicionales (abuelos)
- 🤖 Asistente IA para mediación
- 📈 Análisis avanzados
- 🌍 Multiidioma

### Fase 4: Escalabilidad (Ongoing)
- 🔐 Mejoras de seguridad
- 🌐 Expansión internacional
- 🤝 Integraciones con otros servicios
- 📱 Progressive web app avanzada
- 🎓 Recursos educativos

---

## 💰 Modelo de Negocio

### Freemium
- **Gratis**: 1 hijo, funcionalidad básica
- **Premium ($4.99/mes)**: Hijos ilimitados, reportes avanzados, sin anuncios
- **Plus ($9.99/mes)**: Todo premium + integración de pagos + IA mediadora
- **Family Pro ($14.99/mes)**: Para abogados/mediadores, clientes ilimitados

### Ingresos Alternativos
- Anuncios en versión free
- Partnership con pediatras y escuelas
- Licencia B2B para abogados de familia

---

## 📈 Roadmap Futuro

1. **Mes 1-2**: Lanzamiento MVP
2. **Mes 2-3**: Beta testing con familias piloto
3. **Mes 3-4**: Mejoras basadas en feedback
4. **Mes 4-5**: Lanzamiento público
5. **Mes 5-6**: Marketing y growth
6. **Mes 6+**: Escalabilidad y nuevas funcionalidades

---

## 🎯 Métricas de Éxito

- 10k usuarios registrados en el primer año
- Tasa de retención > 60% después de 3 meses
- Net Promoter Score > 50
- Satisfacción de usuarios > 4.5/5
- Tiempo de soporte < 24 horas

---

## 📞 Equipo Necesario

### MVP (4 personas, 2 meses)
- 1 Full-stack Developer
- 1 Frontend Engineer
- 1 Designer/UX
- 1 QA Engineer

### Fase de Crecimiento (6 personas)
- 2 Full-stack Developers
- 1 Frontend Engineer
- 1 Backend Engineer
- 1 Mobile Developer
- 1 Designer/UX
- 1 Product Manager
- 1 QA Engineer

---

**CoParenting: Construyendo familias más organizadas y menos conflictuadas ❤️**

*Documento de Arquitectura v1.0*
