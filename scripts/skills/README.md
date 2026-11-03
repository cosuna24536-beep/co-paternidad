# Skills de Campaña — CoParenting MX

Scripts locales para producir el contenido multimedia de la campaña de lanzamiento.

## Uso rápido

```bash
# Verificar que todo esté instalado
python scripts/skills/run_skill.py check

# Generar SRT + captions de un reel (rápido, sin FFmpeg)
python scripts/skills/run_skill.py meta reel-1

# Renderizar el video MP4 de un reel
python scripts/skills/run_skill.py render reel-1

# Render + meta en un solo comando
python scripts/skills/run_skill.py all reel-1

# Procesar todos los reels
python scripts/skills/run_skill.py render all
python scripts/skills/run_skill.py meta all
python scripts/skills/run_skill.py all all
```

## Dependencias

| Herramienta | Instalar |
|-------------|----------|
| Python 3.9+ | ya incluido en Windows |
| Pillow | `pip install Pillow` |
| FFmpeg | `winget install ffmpeg` |

Verificar con: `python scripts/skills/run_skill.py check`

## Archivos

| Script | Qué hace |
|--------|----------|
| `run_skill.py` | Orquestador principal — punto de entrada único |
| `reel_render.py` | Renderiza frames con Pillow y ensambla MP4 con FFmpeg |
| `reel_meta.py` | Genera `.srt`, `-caption.txt` y `-meta.json` |

## Salida

Todos los archivos se guardan en:

```
marketing/video-drafts/reels-campana/output/
  reel-1.mp4
  reel-1.srt
  reel-1-caption.txt
  reel-1-meta.json
  reel-2.mp4
  ...
```

## Reels de campaña

| ID | Título | Publicar |
|----|--------|---------|
| `reel-1` | El chat de WhatsApp ya no da para tanto | Día 8, martes/jueves 7-9 am/pm |
| `reel-2` | 3 cosas que sí ayudan al coordinar | Día 10, martes/jueves 7-9 pm |
| `reel-3` | Cómo escribirle sin pelear | Día 13, martes/viernes 7-9 pm |

## Notas

- Los videos son **mudos** — agrega música en Instagram/TikTok al publicar.
- El SRT es para subtítulos automáticos; revísalo antes de publicar.
- Los captions (`-caption.txt`) están listos para copiar y pegar.
