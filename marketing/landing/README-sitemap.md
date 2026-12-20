# Sitemap y robots.txt de la landing

Fecha: 2026-12-20

## Rutas incluidas en `sitemap.xml`

Solo se publican en el sitemap las páginas reales e indexables de esta landing
(`marketing/landing`, dominio `https://coparentingmx.caalisolutions.com`):

- `https://coparentingmx.caalisolutions.com/` -> `marketing/landing/index.html`
  (canonical `https://coparentingmx.caalisolutions.com/`).
- `https://coparentingmx.caalisolutions.com/descargar/` ->
  `marketing/landing/descargar/index.html` (canonical
  `https://coparentingmx.caalisolutions.com/descargar/`).

No se incluyó `<lastmod>`: no hay una fecha de modificación verificable por
contenido y no se quiso declarar una fecha falsa.

No se incluyen rutas legales ni de Firebase Hosting (`public/legal` del sitio
`coparentingmx-legal`): viven en otro dominio y no pertenecen a este sitemap.

## Por qué `/join` queda fuera

`marketing/landing/join/index.html` es una página de invitación familiar: lee el
código de `?code=...`, muestra el código y redirige automáticamente al esquema
`coparentingmx://join`. No es contenido SEO estable (URLs con parámetros por
invitación y redirección a la app). Por eso:

- No aparece en `sitemap.xml`.
- `robots.txt` incluye `Disallow: /join` para que los rastreadores no indexen
  invitaciones ni variantes con `?code=`.

Excluirla de rastreo no afecta a los usuarios que abren el enlace de invitación.

## Publicación (no ejecutada en esta tarea)

Según `marketing/README.md`, la landing se publica en **Cloudflare Pages**,
proyecto `coparentingmx-landing` (URL de respaldo
`https://coparentingmx-landing.pages.dev`, dominio personalizado
`https://coparentingmx.caalisolutions.com`). En el repositorio no hay
`wrangler.toml` ni script documentado con `wrangler pages deploy`; el
procedimiento registrado es la carga directa desde el panel:

1. Abrir Cloudflare Dashboard > Workers & Pages > proyecto
   `coparentingmx-landing` > Deployments.
2. Iniciar un despliegue directo cargando el contenido de `marketing/landing`.
3. Verificar que `sitemap.xml` y `robots.txt` quedan en la raíz del sitio,
   junto a `index.html`, y responden en:
   - `https://coparentingmx.caalisolutions.com/sitemap.xml`
   - `https://coparentingmx.caalisolutions.com/robots.txt`
4. No modificar ni borrar el CNAME
   `coparentingmx.caalisolutions.com` -> `coparentingmx-landing.pages.dev`.

Paso genérico equivalente si se usa otro método de carga: subir
`marketing/landing/sitemap.xml` y `marketing/landing/robots.txt` a la raíz del
sitio publicado (mismo nivel que `index.html`). No se desplegó en esta tarea.
