"""
reel_render.py — Renderizador de Reels de campaña CoParenting MX.

Genera los 3 Reels de Semana 2 en formato 1080×1920 (9:16) con subtítulos SRT.
Usa Pillow + FFmpeg. No requiere nada externo: todo se dibuja con primitivas.

Uso:
    python scripts/skills/reel_render.py              # todos los reels
    python scripts/skills/reel_render.py reel-1       # solo el Reel 1
    python scripts/skills/reel_render.py reel-2 reel-3

Salida: marketing/video-drafts/reels-campana/output/reel-N.mp4 + reel-N.srt
"""
from __future__ import annotations

import sys
import subprocess
import shutil
import tempfile
from pathlib import Path
from typing import NamedTuple

try:
    from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageOps
except ImportError:
    print("ERROR: Pillow no instalado. Ejecuta: pip install Pillow")
    sys.exit(1)

# ── Rutas ────────────────────────────────────────────────────────────────────
ROOT   = Path(__file__).resolve().parents[2]
ASSETS = ROOT / "marketing" / "video-drafts" / "assets"
REFS   = ROOT / "marketing" / "flow-references"
OUT    = ROOT / "marketing" / "video-drafts" / "reels-campana" / "output"
OUT.mkdir(parents=True, exist_ok=True)

# ── Paleta de marca ──────────────────────────────────────────────────────────
INK   = (28,  43,  64)
BLUE  = (47, 107, 229)
CORAL = (233, 135, 127)
WHITE = (255, 255, 255)
PAPER = (247, 244, 237)
MUTED = (107, 122, 141)
DARK_NAVY = (18, 28, 44)

W, H  = 1080, 1920
FPS   = 30

# ── Fuentes Windows (disponibles sin instalar nada) ──────────────────────────
def _font(name: str, size: int) -> ImageFont.FreeTypeFont:
    candidates = {
        "reg":     ["C:/Windows/Fonts/segoeui.ttf",   "C:/Windows/Fonts/arial.ttf"],
        "bold":    ["C:/Windows/Fonts/segoeuib.ttf",  "C:/Windows/Fonts/arialbd.ttf"],
        "display": ["C:/Windows/Fonts/georgiab.ttf",  "C:/Windows/Fonts/georgia.ttf"],
        "light":   ["C:/Windows/Fonts/segoeuil.ttf",  "C:/Windows/Fonts/segoeui.ttf"],
    }
    for path in candidates.get(name, [name]):
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()


# ── Helpers ──────────────────────────────────────────────────────────────────
def _wrap(draw: ImageDraw.ImageDraw, text: str, fnt, max_w: int) -> list[str]:
    lines: list[str] = []
    for para in text.split("\n"):
        cur = ""
        for word in para.split():
            cand = f"{cur} {word}".strip()
            if draw.textbbox((0, 0), cand, font=fnt)[2] <= max_w:
                cur = cand
            else:
                if cur:
                    lines.append(cur)
                cur = word
        if cur:
            lines.append(cur)
    return lines or [""]


def _text_block(draw, text: str, fnt, fill, cx: int, y: int, max_w: int, gap: int = 12) -> int:
    """Draw centered wrapped text; returns y after last line."""
    for line in _wrap(draw, text, fnt, max_w):
        bx = draw.textbbox((0, 0), line, font=fnt)
        lw = bx[2] - bx[0]
        draw.text((cx - lw // 2, y), line, font=fnt, fill=fill)
        y += bx[3] - bx[1] + gap
    return y


def _gradient(top: tuple, bottom: tuple) -> Image.Image:
    img = Image.new("RGB", (W, H))
    px  = img.load()
    for row in range(H):
        t = row / (H - 1)
        c = tuple(round(top[i] * (1 - t) + bottom[i] * t) for i in range(3))
        for col in range(W):
            px[col, row] = c
    return img


def _logo(size: int, opacity: float = 1.0) -> Image.Image | None:
    p = ASSETS / "brand-mark.png"
    if not p.exists():
        return None
    logo = Image.open(p).convert("RGBA").resize((size, size), Image.LANCZOS)
    if opacity < 1.0:
        r, g, b, a = logo.split()
        a = a.point(lambda v: int(v * opacity))
        logo = Image.merge("RGBA", (r, g, b, a))
    return logo


def _paste_logo(canvas: Image.Image, cx: int, cy: int, size: int = 180, opacity: float = 1.0):
    logo = _logo(size, opacity)
    if logo:
        canvas.paste(logo, (cx - size // 2, cy - size // 2), logo)


def _app_screen(path: Path, target_w: int, target_h: int, radius: int = 48) -> Image.Image:
    """Load an app screenshot, fit inside target bounds with rounded corners."""
    img = Image.open(path).convert("RGBA")
    img.thumbnail((target_w, target_h), Image.LANCZOS)
    # pad to exact size
    out = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
    ox = (target_w - img.width) // 2
    oy = (target_h - img.height) // 2
    out.paste(img, (ox, oy))
    # rounded mask
    mask = Image.new("L", (target_w, target_h), 0)
    md = ImageDraw.Draw(mask)
    md.rounded_rectangle([(0, 0), (target_w - 1, target_h - 1)], radius=radius, fill=255)
    out.putalpha(mask)
    return out


def _frames_to_video(frames_dir: Path, out_mp4: Path, fps: int = FPS):
    cmd = [
        "ffmpeg", "-y",
        "-framerate", str(fps),
        "-i", str(frames_dir / "frame_%05d.png"),
        "-c:v", "libx264",
        "-preset", "slow",
        "-crf", "18",
        "-pix_fmt", "yuv420p",
        "-movflags", "+faststart",
        "-vf", "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2",
        str(out_mp4),
    ]
    result = subprocess.run(cmd, capture_output=True, text=True)
    if result.returncode != 0:
        print("FFmpeg error:\n", result.stderr[-800:])
        raise RuntimeError("FFmpeg failed")


# ── SRT helper ────────────────────────────────────────────────────────────────
def _srt_time(seconds: float) -> str:
    h = int(seconds // 3600)
    m = int((seconds % 3600) // 60)
    s = int(seconds % 60)
    ms = int((seconds - int(seconds)) * 1000)
    return f"{h:02d}:{m:02d}:{s:02d},{ms:03d}"


def _write_srt(entries: list[tuple[float, float, str]], path: Path):
    lines = []
    for i, (start, end, text) in enumerate(entries, 1):
        lines.append(str(i))
        lines.append(f"{_srt_time(start)} --> {_srt_time(end)}")
        lines.append(text)
        lines.append("")
    path.write_text("\n".join(lines), encoding="utf-8")
    print(f"  SRT → {path.name}")


# ══════════════════════════════════════════════════════════════════════════════
# REEL 1 — "El chat de WhatsApp ya no da para tanto"
# ══════════════════════════════════════════════════════════════════════════════

def _draw_whatsapp_bubble(draw: ImageDraw.ImageDraw, text: str, x: int, y: int,
                          w: int, side: str = "right", is_time: bool = False) -> int:
    """Draw a WhatsApp-style bubble. Returns height of bubble."""
    fnt = _font("reg", 34)
    lines = _wrap(draw, text, fnt, w - 32)
    line_h = 42
    bubble_h = len(lines) * line_h + 20 + (20 if is_time else 0)
    bubble_w = min(w, max(draw.textbbox((0,0), l, font=fnt)[2] for l in lines) + 32)
    bx = x if side == "left" else (W - 56 - bubble_w)
    color = (220, 248, 198) if side == "right" else WHITE
    draw.rounded_rectangle([(bx, y), (bx + bubble_w, y + bubble_h)], radius=14, fill=color)
    ty = y + 10
    for line in lines:
        draw.text((bx + 16, ty), line, font=fnt, fill=(17, 27, 29))
        ty += line_h
    if is_time:
        tf = _font("reg", 24)
        draw.text((bx + bubble_w - 68, ty + 2), "9:41 ✓✓", font=tf, fill=(134, 150, 160))
    return bubble_h + 10


def render_reel1(fps: int = FPS) -> Path:
    """Reel 1 — WhatsApp caótico → app limpia."""
    print("Renderizando Reel 1 — 'El chat de WhatsApp ya no da para tanto'...")

    # Scenes: (duration_s, draw_fn)
    TOTAL_S = 30.0
    scenes: list[tuple[float, float]] = [
        (0.0,  3.0),   # hook: chat scroll
        (3.0, 12.0),   # chaos: mensajes revueltos
        (12.0, 25.0),  # app: calendario compartido
        (25.0, 30.0),  # CTA: badge Play
    ]
    srt_entries = [
        (0.0,  3.0,  "¿Dónde quedó lo que acordamos?"),
        (3.0, 12.0,  "Horarios, gastos, recibos... todo revuelto"),
        (12.0, 25.0, "Una agenda para los dos hogares"),
        (25.0, 30.0, "Gratis para empezar · Google Play"),
    ]

    with tempfile.TemporaryDirectory() as tmp:
        frames_dir = Path(tmp)
        total_frames = int(TOTAL_S * fps)
        f_disp = _font("display", 72)
        f_bold = _font("bold", 54)
        f_reg  = _font("reg",  40)
        f_sm   = _font("reg",  34)
        f_eyebrow = _font("bold", 28)

        for fi in range(total_frames):
            t = fi / fps
            img = _gradient(DARK_NAVY, (12, 20, 36))
            draw = ImageDraw.Draw(img)
            cx = W // 2

            # ── Escena 1: hook (0–3 s) ──────────────────────────────────────
            if t < 3.0:
                alpha = min(1.0, t / 0.4)
                # Fondo simulando pantalla de chat de WhatsApp
                chat_bg = Image.new("RGB", (W - 80, int(H * 0.72)), (18, 18, 18))
                # Header de chat
                hd = ImageDraw.Draw(chat_bg)
                hd.rectangle([(0, 0), (W - 80, 76)], fill=(31, 31, 31))
                hd.ellipse([(14, 12), (62, 60)], fill=(80, 80, 80))
                hd.text((76, 20), "Co-papá", font=_font("bold", 32), fill=WHITE)
                hd.text((76, 52), "en línea", font=_font("reg", 26), fill=(134, 150, 160))
                # Algunos mensajes caóticos de WhatsApp simulados
                msgs = [
                    ("right", "Mañana llevas a Sofía a la cita"),
                    ("left",  "¿Cuál cita? No me dijiste"),
                    ("right", "El martes te mandé el mensaje"),
                    ("right", "Busca entre los 400 mensajes 🙄"),
                    ("left",  "¿Y el recibo del dentista?"),
                    ("right", "Lo subí hace 3 semanas"),
                    ("left",  "Aquí no aparece nada"),
                ]
                # scroll: mostrar de arriba hacia abajo con leve parallax
                scroll_offset = int(t * 60)
                my = 90 - scroll_offset
                for side, text in msgs:
                    bh = _draw_whatsapp_bubble(hd, text, 10, my, (W - 100), side)
                    my += bh + 4
                img.paste(chat_bg, (40, 240))
                # Overlay con texto hook
                draw.text((cx - 400, 100), "¿Dónde quedó", font=_font("display", 60),
                          fill=WHITE, anchor=None)
                draw.text((cx - 320, 165), "lo que acordamos?", font=_font("display", 60), fill=CORAL)

            # ── Escena 2: chaos (3–12 s) ────────────────────────────────────
            elif t < 12.0:
                tp = (t - 3.0) / 9.0
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                # Título
                _text_block(draw, "Todo revuelto\nen el mismo chat", _font("display", 68),
                            WHITE, cx, 160, W - 120, gap=10)
                # Tarjetas de caos flotantes
                chaos_items = [
                    (120,  520, "📅 Fechas de entrega",  BLUE,  "¿Cuándo?"),
                    (520,  660, "💰 Recibo del dentista", CORAL, "$850 MXN"),
                    (80,   820, "🏫 Horario escolar",    MUTED, "Lunes 7am"),
                    (450,  940, "🩺 Cita pediatra",      (100, 180, 100), "Dr. López"),
                    (140, 1120, "✈️ Viaje vacaciones",   (180, 120, 60), "15 de dic"),
                    (480, 1280, "📸 Foto recibo ropa",   MUTED, "revisa.."),
                ]
                for cx2, cy2, label, color, val in chaos_items:
                    draw.rounded_rectangle([(cx2, cy2), (cx2 + 380, cy2 + 110)],
                                           radius=16, fill=(*color[:3], 180))
                    draw.text((cx2 + 16, cy2 + 14), label, font=_font("bold", 32), fill=WHITE)
                    draw.text((cx2 + 16, cy2 + 60), val,   font=_font("reg",  34), fill=PAPER)
                # Subtítulo
                _text_block(draw, "Horarios · gastos · recibos · citas\ntodo en el mismo chat", _font("reg", 38),
                            MUTED, cx, 1500, W - 120, gap=8)

            # ── Escena 3: app solución (12–25 s) ────────────────────────────
            elif t < 25.0:
                tp = (t - 12.0) / 13.0
                # Fondo azul profundo con gradiente suave
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                # Logo watermark sutil
                _paste_logo(img, cx, H // 2, size=380, opacity=0.06)
                # Encabezado
                _text_block(draw, "Una agenda para\nlos dos hogares", _font("display", 72),
                            WHITE, cx, 120, W - 100, gap=12)
                # Tarjetas de funciones
                features = [
                    ("📅 Calendario compartido",  "Mismas fechas para los dos"),
                    ("💰 Gastos con recibo",       "Balance automático sin discusiones"),
                    ("📝 Acuerdos en claro",       "Lo acordado, visible para ambos"),
                    ("🤖 Asistente de IA",         "Mensajes en tono constructivo"),
                ]
                fy = 440
                for icon_text, desc in features:
                    draw.rounded_rectangle([(60, fy), (W - 60, fy + 120)],
                                           radius=20, fill=(35, 52, 78))
                    draw.text((100, fy + 18), icon_text, font=_font("bold", 42), fill=WHITE)
                    draw.text((100, fy + 68), desc,      font=_font("reg",  36), fill=MUTED)
                    fy += 140

                # App screenshot si existe
                cal_path = REFS / "current-app-calendar-a55.png"
                if cal_path.exists() and tp > 0.3:
                    screen_alpha = min(1.0, (tp - 0.3) / 0.3)
                    screen = _app_screen(cal_path, 540, 960)
                    screen_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                    screen_layer.paste(screen, (cx - 270, 1020))
                    # fade in
                    fa = int(255 * screen_alpha)
                    r2, g2, b2, a2 = screen_layer.split()
                    a2 = a2.point(lambda v: min(v, fa))
                    screen_layer = Image.merge("RGBA", (r2, g2, b2, a2))
                    img = Image.alpha_composite(img.convert("RGBA"), screen_layer).convert("RGB")
                    draw = ImageDraw.Draw(img)

                # Tagline bottom
                draw.text((cx - 320, 1760), "Sin anuncios · Gratis para empezar",
                          font=_font("reg", 38), fill=MUTED)

            # ── Escena 4: CTA (25–30 s) ──────────────────────────────────────
            else:
                tp = (t - 25.0) / 5.0
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                _paste_logo(img, cx, 540, size=300, opacity=0.9)
                _text_block(draw, "CoParenting MX", _font("display", 80), WHITE, cx, 820, W - 80)
                _text_block(draw, "Gratis para empezar", _font("reg", 48), CORAL, cx, 940, W - 80)
                # Badge Google Play simulado
                badge_x, badge_y, badge_w, badge_h = cx - 300, 1080, 600, 160
                draw.rounded_rectangle([(badge_x, badge_y), (badge_x + badge_w, badge_y + badge_h)],
                                       radius=24, fill=(255, 255, 255, 230))
                draw.text((badge_x + 50, badge_y + 20),  "▶",         font=_font("bold", 72), fill=(1, 135, 134))
                draw.text((badge_x + 130, badge_y + 18), "Google Play", font=_font("bold", 42), fill=(17,27,29))
                draw.text((badge_x + 130, badge_y + 68), "Disponible en",font=_font("reg",  34), fill=(80,80,80))

            frame_path = frames_dir / f"frame_{fi:05d}.png"
            img.save(frame_path, "PNG")

        out_mp4 = OUT / "reel-1-whatsapp.mp4"
        _frames_to_video(frames_dir, out_mp4, fps)

    srt_path = OUT / "reel-1-whatsapp.srt"
    _write_srt(srt_entries, srt_path)
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ══════════════════════════════════════════════════════════════════════════════
# REEL 2 — "3 cosas que sí ayudan al coordinar la crianza"
# ══════════════════════════════════════════════════════════════════════════════

def render_reel2(fps: int = FPS) -> Path:
    """Reel 2 — Lista educativa de 3 tips."""
    print("Renderizando Reel 2 — '3 cosas que sí ayudan'...")

    TOTAL_S = 30.0
    srt_entries = [
        (0.0,  3.0,  "3 cosas que hacen la coordinación mucho más fácil"),
        (3.0, 10.0,  "1. Un calendario que ambos vean"),
        (10.0, 18.0, "2. Gastos con recibo y balance claro"),
        (18.0, 26.0, "3. Acuerdos por escrito"),
        (26.0, 30.0, "Todo esto en CoParenting MX • Pruébala gratis"),
    ]

    tips = [
        ("1", "Un calendario\nque ambos vean",    "Mismas fechas para los dos,\nen tiempo real.",
         BLUE, REFS / "current-app-calendar-a55.png"),
        ("2", "Gastos con recibo\ny balance claro", "Sin discusiones por cuentas.\nTodo documentado.",
         CORAL, REFS / "current-app-expenses-a55.png"),
        ("3", "Acuerdos\npor escrito",             "Lo acordado, a la vista.\nNo más 'yo no dije eso'.",
         (80, 170, 100), None),
    ]

    # Scene timing
    t_hook  = (0.0, 3.0)
    t_tips  = [(3.0, 10.0), (10.0, 18.0), (18.0, 26.0)]
    t_cta   = (26.0, 30.0)

    with tempfile.TemporaryDirectory() as tmp:
        frames_dir = Path(tmp)
        total_frames = int(TOTAL_S * fps)

        for fi in range(total_frames):
            t = fi / fps
            img = _gradient(DARK_NAVY, (14, 24, 42))
            draw = ImageDraw.Draw(img)
            cx = W // 2

            # ── Hook ──────────────────────────────────────────────────────────
            if t < t_hook[1]:
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                # Contador visual
                counter_y = 350
                for i in range(3):
                    bx = cx - 310 + i * 220
                    is_active = False  # ninguno activo en el hook
                    draw.ellipse([(bx, counter_y), (bx + 160, counter_y + 160)],
                                 fill=(35, 52, 78) if not is_active else BLUE)
                    num_fnt = _font("bold", 70)
                    nb = draw.textbbox((0, 0), str(i + 1), font=num_fnt)
                    draw.text((bx + 80 - (nb[2]-nb[0])//2, counter_y + 80 - (nb[3]-nb[1])//2),
                              str(i + 1), font=num_fnt, fill=MUTED)
                _text_block(draw, "3 cosas que hacen\nla coordinación\nmucho más fácil",
                            _font("display", 74), WHITE, cx, 600, W - 100, gap=10)
                draw.text((cx - 350, 980), "Si coordinás la crianza entre dos casas,",
                          font=_font("reg", 38), fill=MUTED)
                draw.text((cx - 200, 1030), "esto te va a servir.",
                          font=_font("bold", 38), fill=CORAL)

            # ── Tips ──────────────────────────────────────────────────────────
            elif t < t_cta[0]:
                tip_idx = 0 if t < 10.0 else (1 if t < 18.0 else 2)
                tp_start = t_tips[tip_idx][0]
                tp_end   = t_tips[tip_idx][1]
                progress = (t - tp_start) / (tp_end - tp_start)

                num_str, title, desc, color, screen_path = tips[tip_idx]
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)

                # Contador arriba (círculos, el actual activo)
                counter_y = 90
                for i in range(3):
                    bx = cx - 220 + i * 160
                    active = (i == tip_idx)
                    done   = (i < tip_idx)
                    bg = color if active else ((80, 170, 100) if done else (35, 52, 78))
                    draw.ellipse([(bx, counter_y), (bx + 100, counter_y + 100)], fill=bg)
                    nb = draw.textbbox((0, 0), str(i+1), font=_font("bold", 44))
                    draw.text((bx + 50 - (nb[2]-nb[0])//2, counter_y + 50 - (nb[3]-nb[1])//2),
                              str(i+1), font=_font("bold", 44), fill=WHITE)

                # Número grande
                draw.text((cx - 60, 240), num_str, font=_font("display", 160), fill=(*color, 180))

                # Título del tip
                _text_block(draw, title, _font("display", 76), WHITE, cx, 440, W - 80, gap=12)

                # Descripción
                _text_block(draw, desc, _font("reg", 44), MUTED, cx, 650, W - 100, gap=10)

                # App screenshot si existe y hay suficiente progreso
                if screen_path and screen_path.exists() and progress > 0.2:
                    alpha = min(1.0, (progress - 0.2) / 0.3)
                    screen = _app_screen(screen_path, 760, 1020)
                    layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
                    layer.paste(screen, (cx - 380, 820))
                    r2, g2, b2, a2 = layer.split()
                    a2 = a2.point(lambda v: min(v, int(255 * alpha)))
                    layer = Image.merge("RGBA", (r2, g2, b2, a2))
                    img = Image.alpha_composite(img.convert("RGBA"), layer).convert("RGB")
                    draw = ImageDraw.Draw(img)

            # ── CTA ──────────────────────────────────────────────────────────
            else:
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                _paste_logo(img, cx, 500, size=260, opacity=0.9)
                _text_block(draw, "Todo esto en\nCoParenting MX", _font("display", 72),
                            WHITE, cx, 720, W - 80, gap=12)
                _text_block(draw, "Link en bio · Gratis para empezar",
                            _font("reg", 44), CORAL, cx, 980, W - 80)

            frame_path = frames_dir / f"frame_{fi:05d}.png"
            img.save(frame_path)

        out_mp4 = OUT / "reel-2-tres-cosas.mp4"
        _frames_to_video(frames_dir, out_mp4, fps)

    srt_path = OUT / "reel-2-tres-cosas.srt"
    _write_srt(srt_entries, srt_path)
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ══════════════════════════════════════════════════════════════════════════════
# REEL 3 — "Cómo escribirle al otro papá/mamá sin pelear"
# ══════════════════════════════════════════════════════════════════════════════

def render_reel3(fps: int = FPS) -> Path:
    """Reel 3 — Demo del asistente de IA reescribiendo un mensaje."""
    print("Renderizando Reel 3 — 'Cómo escribirle sin pelear'...")

    TOTAL_S = 30.0
    srt_entries = [
        (0.0,  3.0,  "Antes de mandar ese mensaje..."),
        (3.0, 18.0,  "El asistente de IA reescribe tu mensaje en tono constructivo."),
        (18.0, 24.0, "Ayuda a redactar. No sustituye asesoría profesional."),
        (24.0, 30.0, "Descarga CoParenting MX • Gratis"),
    ]

    MSG_BEFORE = "Otra vez llegas tarde\ny los niños te esperan.\n¡Siempre lo mismo! 😤"
    MSG_AFTER  = "Hoy los niños me comentaron\nque llegarás más tarde.\n¿Podemos coordinar el horario\npara que ellos sepan qué esperar?"

    with tempfile.TemporaryDirectory() as tmp:
        frames_dir = Path(tmp)
        total_frames = int(TOTAL_S * fps)

        for fi in range(total_frames):
            t = fi / fps
            img = _gradient(DARK_NAVY, (12, 22, 38))
            draw = ImageDraw.Draw(img)
            cx = W // 2

            # ── Hook: mensaje "antes" (0–3 s) ─────────────────────────────
            if t < 3.0:
                alpha_in = min(1.0, t / 0.5)
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                _text_block(draw, "Antes de mandar\nese mensaje...", _font("display", 76),
                            WHITE, cx, 180, W - 80, gap=12)
                # Burbuja con mensaje rojo/tenso
                bx, by, bw = 80, 480, W - 160
                # Fondo burbuja roja
                lines_before = _wrap(draw, MSG_BEFORE, _font("reg", 40), bw - 32)
                bh = len(lines_before) * 54 + 40
                draw.rounded_rectangle([(bx, by), (bx + bw, by + bh)],
                                       radius=24, fill=(180, 50, 50))
                ty = by + 20
                for line in lines_before:
                    draw.text((bx + 16, ty), line, font=_font("reg", 40), fill=WHITE)
                    ty += 54
                # Señal de "a punto de enviar"
                draw.rounded_rectangle([(cx - 200, by + bh + 30), (cx + 200, by + bh + 90)],
                                       radius=20, fill=(200, 70, 70))
                draw.text((cx - 100, by + bh + 45), "ENVIAR  ▶",
                          font=_font("bold", 36), fill=WHITE)
                _text_block(draw, "Respira.", _font("display", 80), CORAL, cx, 1100, W - 80)

            # ── Demo IA: transformación (3–18 s) ──────────────────────────
            elif t < 18.0:
                tp = (t - 3.0) / 15.0
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)

                # Header "Asistente IA"
                draw.rounded_rectangle([(60, 80), (W - 60, 196)], radius=20, fill=(30, 50, 80))
                draw.text((100, 100), "🤖  Asistente de IA",
                          font=_font("bold", 46), fill=WHITE)
                draw.text((100, 152), "Reescribiendo en tono constructivo...",
                          font=_font("reg",  34), fill=MUTED)

                # Mensaje ANTES (desvanece)
                before_alpha = max(0, 1.0 - tp * 2.5)
                if before_alpha > 0:
                    bx2, by2, bw2 = 80, 260, W - 160
                    lines_b = _wrap(draw, MSG_BEFORE, _font("reg", 38), bw2 - 32)
                    bh2 = len(lines_b) * 50 + 36
                    draw.rounded_rectangle([(bx2, by2), (bx2 + bw2, by2 + bh2)],
                                           radius=20, fill=(int(180 * before_alpha),
                                                            int(50 * before_alpha),
                                                            int(50 * before_alpha)))
                    ty = by2 + 18
                    for line in lines_b:
                        fill_v = int(255 * before_alpha)
                        draw.text((bx2 + 16, ty), line, font=_font("reg", 38),
                                  fill=(fill_v, fill_v, fill_v))
                        ty += 50

                # Flecha de transformación
                if tp > 0.25:
                    arrow_alpha = min(1.0, (tp - 0.25) / 0.2)
                    ac = int(255 * arrow_alpha)
                    draw.text((cx - 30, 680), "↓", font=_font("bold", 100),
                              fill=(int(BLUE[0]*arrow_alpha), int(BLUE[1]*arrow_alpha),
                                    int(BLUE[2]*arrow_alpha)))
                    _text_block(draw, "De reclamo a propuesta", _font("bold", 44),
                                (ac, ac, ac), cx, 790, W - 80)

                # Mensaje DESPUÉS (aparece)
                after_alpha = max(0.0, min(1.0, (tp - 0.4) / 0.3))
                if after_alpha > 0:
                    bx3, by3, bw3 = 80, 880, W - 160
                    lines_a = _wrap(draw, MSG_AFTER, _font("reg", 38), bw3 - 32)
                    bh3 = len(lines_a) * 50 + 36
                    ga = int(60 * after_alpha)
                    draw.rounded_rectangle([(bx3, by3), (bx3 + bw3, by3 + bh3)],
                                           radius=20, fill=(20, ga + 60, ga + 80))
                    ty = by3 + 18
                    for line in lines_a:
                        fill_v = int(255 * after_alpha)
                        draw.text((bx3 + 16, ty), line, font=_font("reg", 38),
                                  fill=(fill_v, fill_v, fill_v))
                        ty += 50

                    # Checkmark de aprobación
                    if after_alpha > 0.8:
                        draw.text((cx - 100, by3 + bh3 + 20), "✅ Tono constructivo",
                                  font=_font("bold", 40), fill=(100, 220, 150))

            # ── Disclaimer (18–24 s) ───────────────────────────────────────
            elif t < 24.0:
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                # Fondo sutil
                draw.rounded_rectangle([(60, 400), (W - 60, 920)],
                                       radius=28, fill=(25, 40, 62))
                _text_block(draw, "Una herramienta\nde escritura.", _font("display", 76),
                            WHITE, cx, 440, W - 100, gap=12)
                _text_block(draw,
                            "Ayuda a redactar mensajes\nen tono neutral.\n\n"
                            "No sustituye asesoría\nlegal, psicológica\nni mediación profesional.",
                            _font("reg", 40), MUTED, cx, 680, W - 120, gap=10)

            # ── CTA (24–30 s) ──────────────────────────────────────────────
            else:
                draw.rectangle([(0, 0), (W, H)], fill=DARK_NAVY)
                _paste_logo(img, cx, 480, size=260, opacity=0.9)
                _text_block(draw, "CoParenting MX", _font("display", 80), WHITE, cx, 720, W - 80)
                _text_block(draw, "Descarga gratis en Google Play", _font("reg", 44),
                            CORAL, cx, 870, W - 80)
                draw.text((cx - 320, 980), "Link en bio 👆",
                          font=_font("bold", 46), fill=MUTED)

            frame_path = frames_dir / f"frame_{fi:05d}.png"
            img.save(frame_path)

        out_mp4 = OUT / "reel-3-mensaje-ia.mp4"
        _frames_to_video(frames_dir, out_mp4, fps)

    srt_path = OUT / "reel-3-mensaje-ia.srt"
    _write_srt(srt_entries, srt_path)
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ── Entry point ───────────────────────────────────────────────────────────────
REGISTRY = {
    "reel-1": render_reel1,
    "reel-2": render_reel2,
    "reel-3": render_reel3,
}

def main():
    targets = sys.argv[1:] or list(REGISTRY.keys())
    for target in targets:
        if target not in REGISTRY:
            print(f"Desconocido: {target}. Opciones: {', '.join(REGISTRY)}")
            continue
        path = REGISTRY[target]()
        print(f"Listo: {path}")

if __name__ == "__main__":
    main()
