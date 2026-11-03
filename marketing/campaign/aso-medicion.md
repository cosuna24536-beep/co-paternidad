# CoParenting MX — ASO y Medición de Campaña

**Versión:** 1.0 · noviembre 2026

---

## 1. Estado ASO actual (Play Store)

| Elemento | Estado |
|----------|--------|
| Título | "CoParenting MX - Custodia" ✅ |
| Descripción corta | "Agenda de custodia, gastos y acuerdos entre dos hogares. Con asistente de IA." ✅ |
| Descripción larga | Actualizada con secciones por funcionalidad ✅ |
| Ícono | 512×512 PNG ✅ |
| Feature Graphic | 1024×500 PNG ✅ |
| Capturas (phone) | 4 capturas 1080×2340 ✅ |
| Idioma | es-419 ✅ |

### Palabras clave para trackear en Play Console
Ir a **Adquisición de usuarios → Búsqueda de la tienda** para ver términos de búsqueda reales:

Términos objetivo:
- co-parentalidad app
- app custodia compartida
- agenda custodia México
- gastos hijos separados
- crianza compartida app
- calendario custodia
- coparenting México

---

## 2. UTM Links por canal

| Canal | UTM completo |
|-------|-------------|
| Instagram bio | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=instagram&utm_medium=social&utm_campaign=lanzamiento-s1` |
| TikTok bio | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=tiktok&utm_medium=social&utm_campaign=lanzamiento-s1` |
| Facebook orgánico | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=facebook&utm_medium=social&utm_campaign=lanzamiento-s1` |
| WhatsApp (círculo cercano) | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=whatsapp&utm_medium=referral&utm_campaign=circulo-cercano` |
| Landing page CTA | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=landing&utm_medium=web&utm_campaign=lanzamiento-s1` |
| Kit profesionales | `https://play.google.com/store/apps/details?id=com.coparentingmx.app&utm_source=profesionales&utm_medium=referral&utm_campaign=alianzas` |
| Meta Ads (cuando activen) | `utm_source=meta&utm_medium=paid&utm_campaign=paid-s4` |
| Google Ads (cuando activen) | `utm_source=google&utm_medium=paid&utm_campaign=search-s5` |

> Play Console no lee UTM directamente, pero sí el referrer. Para tracking completo se requiere Firebase Analytics + `referrer` en el install.

---

## 3. Eventos Firebase a verificar (checklist pre-lanzamiento)

Antes de activar cualquier pauta, confirmar que estos eventos están disparando:

- [ ] `app_open` — primera apertura
- [ ] `sign_up` — registro completado
- [ ] `login` — sesión iniciada
- [ ] `family_created` — espacio familiar creado
- [ ] `co_parent_invited` — invitación enviada al segundo adulto
- [ ] `expense_added` — primer gasto registrado
- [ ] `paywall_viewed` — vista de planes de pago
- [ ] `subscription_started` — suscripción iniciada
- [ ] `ai_query_sent` — consulta de IA enviada

Sin estos eventos no se puede medir el funnel real ni optimizar pauta.

---

## 4. KPIs semana a semana

| Semana | KPI principal | Meta | Dónde medir |
|--------|--------------|------|-------------|
| 1 | Instalaciones orgánicas | 50 | Play Console |
| 2 | Reseñas en Play | 15 | Play Console |
| 2 | Familias con 2 adultos | 10 | Firebase / BD |
| 4 | CPI (Meta Ads prueba) | < $25 MXN | Meta Ads Manager |
| 4 | Retención D7 | > 25% | Firebase |
| 8 | Suscripciones activas | 40 | RevenueCat |

---

## 5. Checklist ASO — acciones pendientes

- [ ] Responder reseñas iniciales en Play Console (respuesta en < 48 h)
- [ ] Actualizar capturas si el diseño de la app cambia significativamente
- [ ] Agregar video de presentación (opcional, mejora conversión ~15%)
- [ ] Crear producto `essential_yearly` ($599) en Play Console
- [ ] Actualizar Plus en Play Console ($119/mes, $899/año)
- [ ] Configurar ofertas de prueba 7 días en RevenueCat

---

## 6. Links de referencia rápida

| Recurso | URL |
|---------|-----|
| Play Console | https://play.google.com/console |
| Firebase Console | https://console.firebase.google.com |
| RevenueCat Dashboard | https://app.revenuecat.com |
| Landing producción | https://coparentingmx.caalisolutions.com |
| Ficha Play pública | https://play.google.com/store/apps/details?id=com.coparentingmx.app |

---

*Actualizar métricas cada lunes durante las primeras 8 semanas.*
