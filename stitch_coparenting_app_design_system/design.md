# 🎨 Design System - CoParenting

## Documento de Diseño Visual y UX

**Versión:** 1.0  
**Última Actualización:** Mayo 2026  
**Autor:** CoParenting Design Team

---

## 📋 Tabla de Contenidos

1. [Visión de Diseño](#visión-de-diseño)
2. [Principios de Diseño](#principios-de-diseño)
3. [Paleta de Colores](#paleta-de-colores)
4. [Tipografía](#tipografía)
5. [Componentes Principales](#componentes-principales)
6. [Layout y Grid](#layout-y-grid)
7. [Espaciado y Escala](#espaciado-y-escala)
8. [Iconografía](#iconografía)
9. [Animaciones y Transiciones](#animaciones-y-transiciones)
10. [Accesibilidad](#accesibilidad)
11. [Patrones de Interacción](#patrones-de-interacción)
12. [Estados de la UI](#estados-de-la-ui)
13. [Especificaciones Responsive](#especificaciones-responsive)
14. [Componentes Específicos](#componentes-específicos)

---

## 🎯 Visión de Diseño

### Concepto Central

**"Claridad sin Conflicto"**

CoParenting es una aplicación que **simplifica la co-parentalidad** a través de una interfaz limpia, moderna y completamente funcional. El diseño debe transmitir:

- ✅ **Organización** - Todo está en su lugar
- ✅ **Confianza** - Los datos son seguros
- ✅ **Neutralidad** - Sin favorecer a ningún padre
- ✅ **Accesibilidad** - Fácil de usar para todos
- ✅ **Calidez** - Aunque sea una app, trata de familia

### Tono Visual

Elegante pero accesible, moderno pero no frío. Colores suaves que transmiten calma y organización. La interfaz debe sentirse como un "asistente de confianza" más que una "herramienta corporativa".

---

## 🎨 Principios de Diseño

### 1. Claridad Primero
- Información clara y sin ambigüedades
- Jerarquía visual evidente
- Etiquetas claras sin jerga
- Cada elemento tiene un propósito

### 2. Eficiencia
- Menos clics para tareas comunes
- Acciones rápidas visibles
- Evitar anidamiento profundo
- Formularios cortos y simples

### 3. Seguridad de Datos
- Información sensible claramente etiquetada
- Confirmaciones para acciones irreversibles
- Historial de cambios visible
- Transparencia total entre padres

### 4. Inclusividad
- Funciona en cualquier dispositivo
- Legible para personas con baja visión
- Navegación por teclado completa
- Lenguaje inclusivo y respetuoso

### 5. Consistencia
- Patrones visuales predecibles
- Componentes reutilizables
- Comportamientos consistentes
- Familiaridad entre pantallas

### 6. Feedback Inmediato
- Los cambios se ven al instante
- Confirmaciones de acciones
- Estados claros de carga
- Mensajes de error constructivos

---

## 🎨 Paleta de Colores

### Colores Primarios

```
Azul Principal (Confianza y Organización)
├── Azul Oscuro:   #1e40af (Elementos activos)
├── Azul Medio:    #3b82f6 (Botones primarios)
├── Azul Claro:    #93c5fd (Estados hover)
└── Azul Muy Claro: #dbeafe (Fondos, backgrounds)

Gris (Neutralidad)
├── Gris Oscuro:   #374151 (Texto principal)
├── Gris Medio:    #6b7280 (Texto secundario)
├── Gris Claro:    #e5e7eb (Bordes, divisores)
└── Gris Muy Claro: #f3f4f6 (Backgrounds)
```

### Colores de Acento (Semánticos)

```
Verde (Confirmación, Completado)
├── Verde Principal: #10b981 (Confirmaciones)
├── Verde Claro:     #a7f3d0 (Background, hover)
└── Uso: ✅ Eventos confirmados, tareas completadas, balance positivo

Amarillo (Atención, Planificación)
├── Amarillo Principal: #f59e0b (Atención)
├── Amarillo Claro:     #fcd34d (Background, hover)
└── Uso: ⚠️ Tareas pendientes, gastos sin liquidar, eventos en planificación

Rojo (Urgencia, Problemas)
├── Rojo Principal: #ef4444 (Problemas, errores)
├── Rojo Claro:     #fca5a5 (Background, hover)
└── Uso: 🚨 Tareas vencidas, conflictos, acciones peligrosas

Púrpura (Acciones secundarias, Premium)
├── Púrpura Principal: #8b5cf6 (Premium features)
├── Púrpura Claro:     #d8b4fe (Background, hover)
└── Uso: ⭐ Funciones premium, acciones secundarias

Rosa (Identidad, Familia)
├── Rosa Principal: #ec4899 (Acentos emotivos)
├── Rosa Claro:     #fbcfe8 (Background)
└── Uso: ❤️ Branding, elementos de familia, warmth
```

### Paleta en Tailwind CSS

```jsx
// tailwind.config.js
colors: {
  slate: {
    50: '#f8fafc',
    100: '#f1f5f9',
    200: '#e2e8f0',
    300: '#cbd5e1',
    400: '#94a3b8',
    500: '#64748b',
    600: '#475569',
    700: '#334155',
    800: '#1e293b',
    900: '#0f172a',
  },
  blue: {
    50: '#eff6ff',
    100: '#dbeafe',
    200: '#bfdbfe',
    300: '#93c5fd',
    400: '#60a5fa',
    500: '#3b82f6',
    600: '#2563eb',
    700: '#1d4ed8',
    800: '#1e40af',
    900: '#1e3a8a',
  },
  // ... otros colores
}
```

### Ejemplos de Aplicación

```
Elemento                 | Color           | Contraste
------------------------+-----------------|----------
Texto Principal         | slate-900       | AAA
Texto Secundario        | slate-600       | AAA
Background              | slate-50/white  | AAA
Botón Primario          | blue-600        | AAA (white text)
Botón Hover             | blue-700        | AAA
Evento Confirmado       | green-500       | AAA
Evento Planificación    | yellow-500      | AAA
Evento Cancelado        | gray-400        | AA
```

---

## 📝 Tipografía

### Fuentes Seleccionadas

#### Display Font (Headings)
- **Familia:** Inter (Modernista, limpio)
- **Pesos:** 700 (Bold), 600 (Semibold)
- **Uso:** h1, h2, h3, títulos principales

#### Body Font
- **Familia:** Inter (Mismo para coherencia)
- **Pesos:** 400 (Regular), 500 (Medium), 600 (Semibold)
- **Uso:** Párrafos, labels, descripciones

### Escala de Tipografía

```
h1 (Display)    | 2.25rem (36px) | 700 | 1.2  | Hero titles
h2 (Large)      | 1.875rem (30px)| 700 | 1.2  | Main sections
h3 (Medium)     | 1.5rem (24px)  | 700 | 1.3  | Subsections
h4 (Small)      | 1.25rem (20px) | 600 | 1.3  | Card titles
p (Body)        | 1rem (16px)    | 400 | 1.5  | Main text
small (Small)   | 0.875rem (14px)| 400 | 1.5  | Secondary text
micro (Micro)   | 0.75rem (12px) | 500 | 1.4  | Captions, badges
```

### Ejemplos de Uso

```jsx
// Heading Principal
<h1 className="text-4xl font-bold text-slate-900">
  CoParenting
</h1>

// Heading Secundario
<h2 className="text-2xl font-bold text-slate-900">
  Eventos y Actividades
</h2>

// Texto de Cuerpo
<p className="text-base text-slate-600">
  Registra y comparte eventos con el otro padre.
</p>

// Etiqueta Pequeña
<span className="text-xs font-medium text-slate-500">
  Publicado por mamá
</span>
```

---

## 🧩 Componentes Principales

### 1. Botones

#### Botón Primario (CTA)
```jsx
<button className="px-4 py-2 bg-blue-600 text-white rounded-lg 
                   font-medium hover:bg-blue-700 transition-colors">
  Acción Principal
</button>
```
- Uso: Crear evento, guardar, confirmar
- Tamaño: 44px altura mínima (toque)
- Estado hover: bg-blue-700

#### Botón Secundario
```jsx
<button className="px-4 py-2 bg-slate-200 text-slate-900 rounded-lg 
                   font-medium hover:bg-slate-300 transition-colors">
  Acción Secundaria
</button>
```
- Uso: Cancelar, volver, opciones
- Tamaño: 44px altura mínima

#### Botón Terciario (Ghost)
```jsx
<button className="px-4 py-2 text-blue-600 hover:bg-blue-50 rounded-lg 
                   font-medium transition-colors">
  Acción Terciaria
</button>
```
- Uso: Editar, más opciones
- Tamaño: 44px altura mínima

#### Botón de Peligro
```jsx
<button className="px-4 py-2 bg-red-50 text-red-700 hover:bg-red-100 
                   rounded-lg font-medium transition-colors">
  Eliminar
</button>
```
- Uso: Acciones destructivas
- Requiere confirmación

### 2. Tarjetas (Cards)

```jsx
<div className="bg-white rounded-xl p-6 border border-slate-200 
                hover:shadow-lg transition-shadow">
  <div className="flex justify-between items-start mb-3">
    <h4 className="font-bold text-slate-900">Título</h4>
    <span className="text-xs font-semibold text-green-600">Confirmado</span>
  </div>
  <p className="text-sm text-slate-600">Descripción</p>
</div>
```
- Radio: 12px (rounded-xl)
- Padding: 24px (p-6)
- Sombra: Suave en hover
- Borde: 1px slate-200

### 3. Inputs y Formularios

#### Input de Texto
```jsx
<input type="text" placeholder="Escribe aquí..."
       className="w-full px-4 py-2 border border-slate-300 
                  rounded-lg focus:border-blue-500 focus:ring-2 
                  focus:ring-blue-100 transition-colors" />
```
- Radio: 8px
- Padding: 8px-16px
- Focus: border-blue-500 + ring

#### Select/Dropdown
```jsx
<select className="w-full px-4 py-2 border border-slate-300 
                   rounded-lg focus:border-blue-500 focus:ring-2 
                   focus:ring-blue-100">
  <option>Selecciona una opción</option>
</select>
```

#### Textarea
```jsx
<textarea className="w-full px-4 py-3 border border-slate-300 
                     rounded-lg focus:border-blue-500 focus:ring-2 
                     focus:ring-blue-100 resize-none"
          placeholder="Descripción...">
</textarea>
```

### 4. Badges y Labels

```jsx
// Estado Badge
<span className="px-3 py-1 bg-green-100 text-green-800 
                 text-xs font-semibold rounded-full">
  Confirmado
</span>

// Categoría Badge
<span className="px-3 py-1 bg-blue-100 text-blue-800 
                 text-xs font-semibold rounded-full">
  Educación
</span>

// Prioridad Badge
<span className="px-2 py-1 bg-red-100 text-red-800 
                 text-xs font-semibold rounded">
  Alta
</span>
```

### 5. Modales

```jsx
<div className="fixed inset-0 bg-black bg-opacity-50 flex items-center 
                justify-center z-50">
  <div className="bg-white rounded-xl p-6 max-w-md w-full mx-4">
    <h3 className="text-xl font-bold mb-4">Confirmar acción</h3>
    <p className="text-slate-600 mb-6">¿Estás seguro?</p>
    <div className="flex gap-3">
      <button className="flex-1 bg-slate-200 text-slate-900 rounded-lg 
                         font-medium py-2">Cancelar</button>
      <button className="flex-1 bg-red-600 text-white rounded-lg 
                         font-medium py-2">Eliminar</button>
    </div>
  </div>
</div>
```

### 6. Notificaciones/Toasts

```jsx
// Éxito
<div className="fixed bottom-4 right-4 bg-green-500 text-white 
                px-6 py-4 rounded-lg shadow-lg flex items-center gap-3">
  <CheckCircle className="w-5 h-5" />
  <span>Evento creado exitosamente</span>
</div>

// Error
<div className="fixed bottom-4 right-4 bg-red-500 text-white 
                px-6 py-4 rounded-lg shadow-lg flex items-center gap-3">
  <AlertCircle className="w-5 h-5" />
  <span>Error al crear evento</span>
</div>
```

---

## 📐 Layout y Grid

### Sistema de Grid

```
Desktop (1200px+)
├── Container: max-w-7xl
├── Gaps: 24px
└── Columns: 12

Tablet (768px-1199px)
├── Container: max-w-4xl
├── Gaps: 20px
└── Columns: 8

Mobile (< 768px)
├── Container: 100% - 32px padding
├── Gaps: 16px
└── Columns: 4
```

### Estructura Base

```jsx
<div className="min-h-screen bg-gradient-to-br from-slate-50 
                via-blue-50 to-slate-100">
  {/* Header */}
  <header className="sticky top-0 z-50 bg-white/80 backdrop-blur-md 
                     border-b border-slate-200/50">
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4">
      {/* Contenido */}
    </div>
  </header>

  {/* Main */}
  <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
    {/* Contenido */}
  </main>

  {/* Footer */}
  <footer className="border-t border-slate-200 bg-white mt-12">
    <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-6">
      {/* Contenido */}
    </div>
  </footer>
</div>
```

---

## 📏 Espaciado y Escala

### Escala de Espaciado (Basada en 4px)

```
0   = 0px
1   = 4px
2   = 8px
3   = 12px
4   = 16px
5   = 20px
6   = 24px
7   = 28px
8   = 32px
10  = 40px
12  = 48px
16  = 64px
20  = 80px
24  = 96px
```

### Aplicación

```jsx
{/* Padding grande */}
<div className="p-8">Contenido</div>

{/* Padding pequeño */}
<div className="p-4">Contenido</div>

{/* Margin gap entre elementos */}
<div className="mb-6">Elemento 1</div>
<div>Elemento 2</div>

{/* Gap en flexbox */}
<div className="flex gap-4">
  <div>Elemento A</div>
  <div>Elemento B</div>
</div>
```

---

## 🎯 Iconografía

### Librería de Iconos

- **Librería:** Lucide React
- **Tamaño base:** 24px (w-6 h-6)
- **Color:** Hereda del texto padre
- **Stroke:** 2px

### Iconos Principales

```
Evento           → Calendar
Gasto            → DollarSign
Tareas           → AlertCircle / CheckCircle
Usuario          → Users
Ubicación        → MapPin
Agregar          → Plus
Eliminar         → Trash2
Editar           → Edit2
Ver              → Eye
Ocultar          → EyeOff
Confirmado       → CheckCircle
Pendiente        → Circle
Menú             → Menu
Cerrar           → X
Anterior         → ChevronLeft
Siguiente        → ChevronRight
Descarga         → Download
Compartir        → Share2
Configuración    → Settings
Notificación     → Bell
Buscar           → Search
```

### Implementación

```jsx
// Icono con texto
<button className="flex items-center gap-2">
  <Plus className="w-5 h-5" />
  Nuevo Evento
</button>

// Icono solo (con aria-label)
<button aria-label="Eliminar" className="p-2">
  <Trash2 className="w-5 h-5" />
</button>

// Icono con color específico
<CheckCircle className="w-6 h-6 text-green-600" />
```

---

## ✨ Animaciones y Transiciones

### Principios de Animación

- **Duración base:** 300ms
- **Easing:** ease-in-out
- **Efecto:** Transición suave, sin excesos
- **Propósito:** Feedback visual, no distracción

### Transiciones Comunes

```css
/* Transición de color */
.transition-colors {
  transition-property: background-color, border-color, color;
  transition-duration: 200ms;
  transition-timing-function: ease-in-out;
}

/* Transición de sombra */
.transition-shadow {
  transition-property: box-shadow;
  transition-duration: 300ms;
  transition-timing-function: ease-in-out;
}

/* Transición de opacidad */
.transition-opacity {
  transition-property: opacity;
  transition-duration: 200ms;
  transition-timing-function: ease-in-out;
}
```

### Estados con Animación

```jsx
// Hover en card
<div className="hover:shadow-lg transition-shadow cursor-pointer">
  Card con animación
</div>

// Botón con transición
<button className="bg-blue-600 hover:bg-blue-700 transition-colors 
                   active:scale-95">
  Botón con presión
</button>

// Fade in en carga
<div className="animate-fadeIn">
  Contenido que aparece
</div>
```

### Animaciones Personalizadas

```jsx
// En tailwind.config.js
keyframes: {
  fadeIn: {
    '0%': { opacity: '0' },
    '100%': { opacity: '1' },
  },
  slideIn: {
    '0%': { transform: 'translateY(10px)', opacity: '0' },
    '100%': { transform: 'translateY(0)', opacity: '1' },
  },
},
animation: {
  fadeIn: 'fadeIn 0.3s ease-in-out',
  slideIn: 'slideIn 0.3s ease-in-out',
}
```

---

## ♿ Accesibilidad

### Estándares

- **WCAG 2.1 Level AA** mínimo
- **Contraste:** 4.5:1 para texto normal, 3:1 para texto grande
- **Teclado:** Todo navegable sin ratón
- **Pantalla de lectura:** Semántica HTML correcta

### Implementación

#### 1. Etiquetas y ARIA

```jsx
// Input con label
<label htmlFor="event-title" className="block text-sm font-medium">
  Título del Evento
</label>
<input id="event-title" type="text" />

// Botón con aria-label
<button aria-label="Eliminar evento">
  <Trash2 className="w-5 h-5" />
</button>

// Sección con aria-live
<div aria-live="polite" aria-atomic="true">
  {notification}
</div>
```

#### 2. Navegación por Teclado

```jsx
// Tab index
<button tabIndex={0}>Accesible con teclado</button>

// Focus visible
button:focus-visible {
  outline: 2px solid #2563eb;
  outline-offset: 2px;
}
```

#### 3. Contraste de Color

```
Texto en fondo   | Contraste | Cumple WCAG
-----------------+-----------+----------
Slate-900 / 50   | 18.3:1    | AAA ✓
Slate-600 / 50   | 7.4:1     | AAA ✓
Blue-600 / 50    | 9.8:1     | AAA ✓
Blue-600 / white | 4.8:1     | AA ✓
```

#### 4. Tamaño de Touch

```jsx
// Mínimo 44x44px para elementos interactivos
<button className="w-11 h-11 flex items-center justify-center">
  {/* Contenido */}
</button>
```

---

## 🎮 Patrones de Interacción

### Crear Evento

```
Usuario abre tab "Eventos"
         ↓
Usuario clickea "+ Nuevo Evento"
         ↓
Modal/Pantalla de creación aparece
         ↓
Usuario completa formulario
         ↓
Usuario clickea "Guardar"
         ↓
Toast de éxito aparece
         ↓
Evento aparece en lista
```

### Eliminar Evento

```
Usuario hace hover en evento
         ↓
Botón eliminar aparece
         ↓
Usuario clickea eliminar
         ↓
Modal de confirmación aparece
         ↓
Usuario confirma
         ↓
Toast de eliminación
         ↓
Evento desaparece de lista
```

### Editar Gasto

```
Usuario hace hover en gasto
         ↓
Botón editar visible
         ↓
Usuario clickea editar
         ↓
Formulario pre-rellenado
         ↓
Usuario modifica
         ↓
Usuario guarda
         ↓
Toast de actualización
         ↓
Lista se actualiza
```

---

## 🎯 Estados de la UI

### Estados de Evento

```
Confirmado  → Icono ✓, Color verde, texto "Confirmado"
Planificación → Icono ?, Color amarillo, texto "Planificación"
Pendiente   → Icono ⚠, Color naranja, texto "Pendiente"
Cancelado   → Icono ✗, Color gris, texto "Cancelado"
```

### Estados de Gasto

```
Pendiente   → Fondo naranja claro, Badge "Pendiente"
Liquidado   → Fondo verde claro, Badge "Liquidado"
Disputado   → Fondo rojo claro, Badge "Disputado"
```

### Estados de Tarea

```
Pendiente     → Icono círculo, no tachada
En Progreso   → Icono reloj, color azul
Completada    → Icono check verde, tachada
Vencida       → Icono alerta roja, tachada
```

### Estados de Botones

```
Normal  → Color base, cursor pointer
Hover   → Color más oscuro, sombra suave
Focus   → Outline 2px, outline-offset 2px
Active  → Scale 95%, color aún más oscuro
Disabled → Opacidad 50%, cursor not-allowed
Loading  → Spinner, texto cambia a "Cargando..."
```

---

## 📱 Especificaciones Responsive

### Breakpoints

```
Mobile:       < 640px   (default styling)
Tablet:       640px     (sm)
Tablet Large: 1024px    (lg)
Desktop:      1280px    (xl)
Desktop XL:   1536px    (2xl)
```

### Cambios por Breakpoint

#### Layout de Grid

```jsx
// Desktop: 2 columnas
// Tablet: 1 columna
<div className="grid grid-cols-1 md:grid-cols-2 gap-4">
  <Card />
  <Card />
</div>
```

#### Padding y Márgenes

```jsx
// Desktop: p-8
// Mobile: p-4
<div className="p-4 md:p-8">
  Contenido con padding adaptativo
</div>
```

#### Visibilidad

```jsx
// Visible solo en mobile
<div className="md:hidden">
  Menú móvil
</div>

// Visible solo en desktop
<div className="hidden md:block">
  Sidebar
</div>
```

#### Tipografía

```jsx
// h1: 30px móvil, 36px desktop
<h1 className="text-2xl md:text-4xl font-bold">
  Título Responsivo
</h1>
```

---

## 🎨 Componentes Específicos

### Header

```jsx
<header className="sticky top-0 z-50 bg-white/80 backdrop-blur-md 
                   border-b border-slate-200/50 shadow-sm">
  <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-4">
    <div className="flex items-center justify-between">
      {/* Logo y Branding */}
      <div className="flex items-center gap-3">
        <div className="w-12 h-12 rounded-full bg-gradient-to-br 
                        from-rose-400 to-pink-600 flex items-center 
                        justify-center text-white text-xl font-bold">
          ❤️
        </div>
        <div>
          <h1 className="text-2xl font-bold text-slate-900">CoParenting</h1>
          <p className="text-sm text-slate-500">Crianza coordinada</p>
        </div>
      </div>

      {/* Usuario */}
      <div className="flex items-center gap-4">
        <div className="text-right hidden sm:block">
          <p className="text-sm font-medium text-slate-900">Mamá</p>
          <p className="text-xs text-slate-500">Sesión iniciada</p>
        </div>
      </div>
    </div>
  </div>
</header>
```

### Selector de Hijo

```jsx
<div className="mb-8">
  <div className="flex items-center gap-2 mb-4">
    <Users className="w-5 h-5 text-slate-600" />
    <h2 className="text-lg font-semibold text-slate-900">Mis Hijos</h2>
  </div>
  <div className="flex gap-3 flex-wrap">
    {children.map(child => (
      <button
        key={child.id}
        onClick={() => setSelectedChild(child.id)}
        className={`px-5 py-3 rounded-xl font-medium transition-all ${
          selectedChild === child.id
            ? 'bg-gradient-to-r from-blue-500 to-blue-600 text-white shadow-lg'
            : 'bg-white text-slate-700 border border-slate-200'
        }`}
      >
        <span className="text-xl mr-2">{child.photo}</span>
        {child.name}
      </button>
    ))}
  </div>
</div>
```

### Tarjeta de Evento

```jsx
<div className="bg-white rounded-xl p-5 border border-slate-200 
                hover:shadow-lg transition-all group">
  <div className="flex justify-between items-start mb-3">
    <div className="flex items-start gap-3">
      <span className="text-3xl">{getTypeIcon(event.type)}</span>
      <div className="flex-1">
        <h4 className="font-bold text-slate-900">{event.title}</h4>
        <p className="text-xs text-slate-500">Publicado por {event.createdBy}</p>
      </div>
    </div>
    <button className="p-2 opacity-0 group-hover:opacity-100 
                       transition-opacity text-red-500">
      <Trash2 className="w-4 h-4" />
    </button>
  </div>

  <div className="space-y-2 mb-4">
    <div className="flex items-center gap-2 text-sm text-slate-600">
      <Calendar className="w-4 h-4" />
      <span>{event.date} {event.time}</span>
    </div>
    {event.location && (
      <div className="flex items-center gap-2 text-sm text-slate-600">
        <MapPin className="w-4 h-4" />
        <span>{event.location}</span>
      </div>
    )}
  </div>

  <div className="flex justify-between items-center pt-3 border-t border-slate-100">
    <span className="text-xs font-semibold uppercase text-green-600">
      {event.status}
    </span>
  </div>
</div>
```

### Tarjeta de Gasto

```jsx
<div className="bg-white rounded-xl p-4 border border-slate-200 
                hover:shadow-md transition-all">
  <div className="flex items-start justify-between">
    <div className="flex-1">
      <div className="flex items-center gap-3 mb-2">
        <span className="px-3 py-1 rounded-full text-sm font-semibold 
                         bg-blue-100 text-blue-800">
          {expense.category}
        </span>
        <span className="text-xs text-slate-500">{expense.date}</span>
      </div>
      <h4 className="font-bold text-slate-900 mb-1">
        {expense.description}
      </h4>
      <p className="text-sm text-slate-600">
        Pagado por <span className="font-semibold">{expense.paidBy}</span>
      </p>
    </div>
    <div className="text-right">
      <p className="text-2xl font-bold text-slate-900">
        ${expense.amount.toLocaleString()}
      </p>
      <span className="text-xs font-semibold uppercase text-green-600">
        {expense.status}
      </span>
    </div>
  </div>
</div>
```

### Tab Navigation

```jsx
<div className="flex gap-2 bg-white rounded-xl p-1 w-fit shadow-sm 
                border border-slate-200">
  {tabs.map(tab => (
    <button
      key={tab.id}
      onClick={() => setActiveTab(tab.id)}
      className={`px-4 py-2 rounded-lg font-medium flex items-center 
                  gap-2 transition-all ${
        activeTab === tab.id
          ? 'bg-gradient-to-r from-blue-500 to-blue-600 text-white'
          : 'text-slate-600 hover:text-slate-900'
      }`}
    >
      <tab.icon className="w-4 h-4" />
      {tab.label}
    </button>
  ))}
</div>
```

---

## 📐 Especificaciones de Espacios

### Elementos Largos

```
Event Card / Expense Card
├── Padding: 20px (p-5)
├── Gap vertical interno: 12px
├── Border radius: 12px (rounded-xl)
├── Border: 1px slate-200
└── Sombra hover: lg
```

### Formularios

```
Input / Textarea
├── Height: 40px (8px padding + 24px content)
├── Padding horizontal: 16px (px-4)
├── Padding vertical: 8px (py-2)
├── Border radius: 8px (rounded-lg)
├── Border: 1px slate-300
├── Focus ring: 2px blue-100
└── Placeholder color: slate-400
```

### Espacios Comunes

```
Section > Section    : 48px gap (my-12)
Card > Card          : 16px gap (gap-4)
Element > Element    : 12px gap (gap-3)
Item > Item (inline) : 8px gap (gap-2)
Text + Icon          : 8px gap (gap-2)
```

---

## 🎯 Validación y Feedback

### Feedback Visual

```jsx
// Error en input
<div className="relative">
  <input className="border-2 border-red-500 rounded-lg" />
  <span className="text-xs text-red-600 mt-1">Este campo es requerido</span>
</div>

// Éxito
<div className="flex items-center gap-2 p-4 bg-green-50 
                border border-green-200 rounded-lg">
  <CheckCircle className="w-5 h-5 text-green-600" />
  <span className="text-sm text-green-800">Guardado correctamente</span>
</div>

// Loading
<div className="flex items-center gap-2">
  <div className="w-4 h-4 border-2 border-blue-200 border-t-blue-600 
                  rounded-full animate-spin" />
  <span>Cargando...</span>
</div>
```

---

## 🎨 Dark Mode (Futuro)

### Paleta para Dark Mode

```
Background Principal:  #0f172a (slate-950)
Background Secundario: #1e293b (slate-800)
Texto Principal:       #f1f5f9 (slate-100)
Texto Secundario:      #cbd5e1 (slate-300)
Card Background:       #1e293b (slate-800)
Borde:                 #334155 (slate-700)
```

### Implementación (Futura)

```jsx
// Con Tailwind dark mode
<div className="bg-white dark:bg-slate-900 text-slate-900 dark:text-slate-100">
  Contenido
</div>
```

---

## 📋 Checklist de Implementación

- [ ] Colores en tailwind.config.js
- [ ] Fuentes Inter importadas
- [ ] Componentes base creados
- [ ] Header responsivo
- [ ] Main layout con grid
- [ ] Tabs de navegación
- [ ] Cards de evento/gasto
- [ ] Formularios con validación
- [ ] Botones en todos los estados
- [ ] Animaciones sutiles
- [ ] Accesibilidad WCAG AA
- [ ] Testing en múltiples dispositivos
- [ ] Performance optimizado

---

## 📚 Referencias

- [Tailwind CSS Docs](https://tailwindcss.com)
- [WCAG 2.1 Guidelines](https://www.w3.org/WAI/WCAG21/quickref/)
- [Lucide Icons](https://lucide.dev)
- [Material Design 3](https://m3.material.io)
- [Smashing Magazine UX](https://www.smashingmagazine.com)

---

**CoParenting Design System v1.0**

*Documento vivo - Última actualización: Mayo 2026*

*Para actualizaciones o sugerencias, contacta al equipo de diseño.*

