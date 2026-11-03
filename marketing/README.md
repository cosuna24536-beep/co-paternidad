# Kit promocional CoParenting MX

La landing está publicada en Cloudflare Pages, proyecto `coparentingmx-landing`,
con URL de respaldo `https://coparentingmx-landing.pages.dev`. El dominio
personalizado es `https://coparentingmx.caalisolutions.com`; su DNS se administra
en Cloudflare y el dominio está registrado en Hostinger. Las páginas legales
siguen alojadas por separado en Firebase Hosting (`coparentingmx-legal`).

## Landing

- `landing/index.html` — página responsive con funciones, pasos, planes, FAQ,
  enlaces legales, URL canónica y metadatos Open Graph/Twitter para tarjetas al
  compartir.
- `landing/styles.css` — estilos y comportamiento responsive/reduced-motion.
- `landing/assets/brand-mark.png` — marca de la app.
- `landing/assets/social-preview.png` — imagen horizontal 1200 × 630 para vistas
  previas en WhatsApp y redes, con una captura real sanitizada del calendario.

Para verla localmente desde la raíz del repositorio:

```powershell
python -m http.server 8765 --directory marketing/landing
```

Abre `http://localhost:8765`. Para volver a desplegar solo la landing, abre el
proyecto `coparentingmx-landing` en Cloudflare Dashboard > Workers & Pages >
Deployments, inicia un despliegue directo y carga el contenido de
`marketing/landing`. No modificar ni borrar el CNAME
`coparentingmx.caalisolutions.com` → `coparentingmx-landing.pages.dev` mientras
el dominio siga conectado. Firebase se conserva únicamente para el hosting legal.
Después del despliegue, compartir la URL canónica y permitir que WhatsApp vuelva
a rastrearla; sus vistas previas pueden tardar en actualizarse por caché. La
imagen debe responder directamente como `image/png`, sin redirecciones a HTML.

## Videos

`video-drafts/output/` contiene cuatro clips verticales MP4 de 720 × 1280,
subtítulos SRT y los cuadros PNG usados para el montaje. Son borradores mudos,
con texto integrado y demostraciones gráficas ficticias; no contienen
grabaciones de pantallas reales, voces, música ni datos personales.

- `01-agenda-compartida.mp4`
- `02-coordinacion-clara.mp4`
- `03-empieza-en-tres-pasos.mp4`
- `04-planes-transparentes.mp4`

El generador está en `video-drafts/render_clips.py`; requiere Python 3, Pillow
y FFmpeg. Se puede volver a ejecutar desde la raíz:

```powershell
python marketing/video-drafts/render_clips.py
```

Antes de publicar los clips, revisar legibilidad en móvil, agregar voz/música
con licencia si se desea, subtítulos accesibles en plataforma y el destino
actual de Google Play. El cuarto video debe volver a cotejar precios y cuotas
con la tienda antes de difundirse.

### Clips con capturas reales

`video-drafts/ready-for-review/` contiene tres clips verticales nuevos, 1080 ×
1920, de aproximadamente 14.5 segundos cada uno. Usan la apertura animada del
logo del video de referencia enviado el 27 de octubre de 2026 y capturas
actuales de calendario, gastos e inicio de la app. No tienen audio; el texto
está integrado y cada clip incluye un SRT independiente. Las capturas que
muestran un nombre usan el perfil ficticio “Alex”; en calendario se oculta por
completo la franja con el régimen familiar.

- `01-agenda-compartida.mp4`
- `02-gastos-con-claridad.mp4`
- `03-coordinacion-en-un-lugar.mp4`

Los JPG `*-poster.jpg` son portadas para revisión. El render se reproduce con:

```powershell
python marketing/video-drafts/render_real_short_videos.py
```

La carpeta `assets/` contiene el inicio animado y la captura de inicio de
sesión demo necesarios para regenerar los clips. Las imágenes generadas que
acompañaban el material de referencia no se usaron: muestran interfaces
ficticias y una promesa de “Mediación Inteligente” que no se debe anunciar
como función real de la app.

Los clips son borradores listos para revisión, no se han publicado ni enviado
a redes. Antes de publicar, añadir música con licencia si se desea y verificar
que el enlace y la ficha de Google Play sigan vigentes.

### Serie de seis Reels con voz

`video-drafts/six-reels-20261028/` contiene seis Reels finales de 1080 × 1920,
con narración en español mexicano, subtítulos integrados, SRT editables, portadas,
copys y orden sugerido de publicación. Duran entre 25 y 34 segundos. Se usaron
capturas auténticas con datos privados recortados y gráficos ilustrativos
marcados como ejemplos. No se publicaron.

- `01-fechas-entre-mensajes.mp4`
- `02-tres-habitos-para-coordinar.mp4`
- `03-un-mensaje-mas-neutral.mp4`
- `04-gastos-y-comprobantes.mp4`
- `05-informacion-de-salud-organizada.mp4`
- `06-invita-al-otro-adulto.mp4`

La carpeta incluye `README.md`, el documento editorial `guiones-y-copys.md` y
una vista conjunta de las portadas. El render reproducible está en
`video-drafts/render_six_reels.py`.

## Publicaciones estáticas

`social-posts/output/` contiene tres tarjetas PNG verticales de 1080 × 1350.
Los textos, descripciones alternativas y reglas de publicación están en
`social-posts/copy.md`. Se generan con:

```powershell
python marketing/social-posts/render_posts.py
```
