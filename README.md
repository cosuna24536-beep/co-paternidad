# 🏠 CoParenting MX - Crianza Coordinada sin Conflictos

> **CoParenting MX** es la plataforma móvil oficial diseñada para que padres separados gestionen la crianza de sus hijos de forma organizada, pacífica, transparente y con validez legal, reduciendo la fricción y evitando confrontaciones innecesarias.

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter)](https://flutter.dev)
[![TypeScript](https://img.shields.io/badge/TypeScript-5.x-3178C6?logo=typescript)](https://www.typescriptlang.org/)
[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-16-4169E1?logo=postgresql)](https://www.postgresql.org/)
[![Docker](https://img.shields.io/badge/Docker-Compose-2496ED?logo=docker)](https://www.docker.com/)
[![Google Play](https://img.shields.io/badge/Google_Play-v1.0.6-34A853?logo=googleplay)](https://play.google.com/console)
[![RevenueCat](https://img.shields.io/badge/RevenueCat-In--App_Purchases-E75252)](https://www.revenuecat.com/)

---

## 🎯 ¿Qué es CoParenting MX?

CoParenting MX resuelve los desafíos cotidianos de la paternidad compartida en México e Hispanoamérica. Centraliza el cuidado de los hijos en un entorno seguro donde ambos progenitores tienen acceso simétrico a la información escolar, médica y financiera sin necesidad de interacción hostil:

- 📅 **Calendario de Custodia y Eventos:** Citas médicas, vacaciones, entregas escolares y actividades extracurriculares en tiempo real.
- 💰 **Finanzas y Gastos Compartidos:** Registro contable 50/50 con subida de comprobantes/facturas y **liquidación formal de balances**.
- 📖 **Diario de Crecimiento:** Fotos, notas y momentos importantes con reacciones en vivo.
- 🩺 **Expediente Médico Pediátrico:** Alergias, cartilla de vacunación, tipo de sangre y contactos de emergencia siempre a la mano.
- 🤖 **Mediador IA (Google Gemini):** Asistente inteligente que redacta acuerdos pacíficos, filtra mensajes agresivos y sugiere soluciones neutrales.
- ⚖️ **Reportes Certificados en PDF:** Generación de informes con sello de tiempo criptográfico y trazabilidad de auditoría válidos ante juzgados de lo familiar.

---

## 🏗️ Stack Tecnológico

```text
┌─────────────────────────────────────────────────────────────────┐
│                    CoParenting MX (Ecosistema)                  │
└─────────────────────────────────────────────────────────────────┘
                               │
            ┌──────────────────┴──────────────────┐
            ▼                                     ▼
┌───────────────────────┐             ┌───────────────────────┐
│     Móvil Flutter     │             │      Backend API      │
│  (Android / iOS)      │             │  (Node.js / Express)  │
│                       │             │                       │
│ • Flutter 3.x (Dart)  │   REST/WS   │ • TypeScript / Node   │
│ • Material 3          │ ──────────► │ • PostgreSQL 16       │
│ • Tema Claro / Oscuro │             │ • Docker Container    │
│ • RevenueCat SDK      │             │ • Google Gemini SDK   │
│ • Google Sign-In      │             │ • Migraciones SQL     │
└───────────────────────┘             └───────────────────────┘
                                                  │
                                                  ▼
                                      ┌───────────────────────┐
                                      │     Infraestructura   │
                                      │  (Servidor Ubuntu)    │
                                      │                       │
                                      │ • Docker Compose      │
                                      │ • Nginx Reverse Proxy │
                                      │ • SSL / TLS           │
                                      └───────────────────────┘
```

---

## 💳 Planes Comerciales

La suscripción se cobra por familia: el pagador invita al otro progenitor sin
que este compre una segunda suscripción. El plan Gratis ofrece coordinación
básica sin IA; Esencial quita anuncios y agrega herramientas completas más 10
consultas de IA al mes. Plus ofrece 25 consultas mensuales.

| Plan | Precio | Prueba | Incluye |
| :--- | :--- | :--- | :--- |
| Gratis | $0 MXN | Permanente | Coordinación básica, sin IA; anuncios discretos previstos |
| Familiar Esencial | $69 MXN/mes | 14 días | Organización completa, sin anuncios y 10 consultas IA por familia/mes |
| Familiar Plus IA (Mensual) | $139 MXN/mes | 10 días | Todo Esencial y 25 consultas IA por familia/mes |
| Familiar Plus IA (Anual) | $999 MXN/año | 10 días | Todo Plus; 25 consultas IA por familia/mes |

Durante la prueba de Plus se permiten hasta 10 consultas de IA. Los $999/año
equivalen a $83.25/mes (ahorro aproximado de 40% frente al precio mensual).
Las ofertas, el cobro y la cancelación dependen de la configuración real de las
tiendas. El SDK y las unidades publicitarias del plan Gratis aún deben
configurarse; hasta entonces Gratis funciona sin anuncios. Consulta
[`docs/plan-comercial.md`](docs/plan-comercial.md) para el alcance y pendientes.

---

## 📂 Estructura del Repositorio

```text
co-paternidad/
├── apps/
│   ├── api/                   # Backend Express + PostgreSQL (TypeScript)
│   │   ├── src/migrations/    # Migraciones SQL versionadas (001 a 011)
│   │   ├── src/server.ts      # Servidor API y endpoints REST
│   │   └── Dockerfile         # Imagen para producción
│   ├── mobile/                # Almacén de credenciales y claves de subida
│   └── mobile-flutter/        # Aplicación móvil Flutter (Android / iOS)
│       ├── lib/screens/       # Pantallas de la aplicación
│       ├── lib/services/      # Servicios (Auth, API, RevenueCat, Notificaciones, Temas)
│       └── android/           # Configuración nativa Android y key.properties
├── deploy/
│   └── selfhost/              # Manifiestos de Docker Compose para despliegue en servidor
├── docs/                      # Documentación de privacidad, store y legal
├── scripts/                   # Scripts PowerShell de análisis, salud y despliegue
├── ARQUITECTURA_TECNICA.md    # Documento de arquitectura de sistemas
├── GUIA_COPARENTING.md        # Manual de uso para padres y tutores
├── FAQ.md                     # Preguntas frecuentes técnicas y legales
└── README.md                  # Este documento
```

---

## 🚀 Inicio Rápido para Desarrolladores

### Prerrequisitos
- [Flutter SDK](https://flutter.dev) (versión 3.24 o superior)
- [Node.js](https://nodejs.org/) (versión 20+ LTS) y npm
- [Docker](https://www.docker.com/) y Docker Compose
- Android SDK configurado

### 1. Iniciar el Backend Local o en Servidor
```bash
# Instalar dependencias
npm run api:install

# Ejecutar migraciones de base de datos
npm run api:migrate

# Iniciar servidor en modo desarrollo
npm run api:dev
```

### 2. Iniciar la Aplicación Móvil en Dispositivo Físico o Emulador
```bash
# Iniciar app en dispositivo Android conectado
npm run flutter:android

# O ejecutar análisis estático de código
powershell ./scripts/run_flutter_analyze.ps1
```

### 3. Compilar Paquete de Producción para Google Play
```bash
cd apps/mobile-flutter
flutter build appbundle --release
```
El archivo firmado resultante se ubicará en:
`apps/mobile-flutter/build/app/outputs/bundle/release/app-release.aab`

---

## 🛡️ Privacidad y Seguridad Legal

- **Cifrado de Extremo a Extremo en Reposo y Tránsito:** Todo el tráfico viaja mediante HTTPS/TLS y las credenciales se autentican mediante tokens JWT.
- **Trazabilidad Inmutable:** Cada registro de gasto, evento o cambio en el expediente médico guarda autor, fecha y hora exacta para evitar modificaciones unilaterales.
- **Reportes Certificados:** Los documentos generados incluyen firmas de hash SHA-256 para validación de no alteración ante juzgados familiares.

---

## 📄 Licencia y Contacto
Desarrollado para **CoParenting MX** por C&A Solutions. Todos los derechos reservados.
