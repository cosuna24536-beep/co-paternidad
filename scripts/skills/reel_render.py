"""
reel_render.py — Reels CoParenting MX con capturas reales del Samsung A55.

Genera 3 Reels 1080×1920 (9:16) con phone mockup, animaciones y screenshots reales.
Requiere: Pillow + FFmpeg.
"""
from __future__ import annotations
import sys, subprocess, tempfile, math
from pathlib import Path

try:
    from PIL import Image, ImageDraw, ImageFont, ImageFilter
except ImportError:
    print("ERROR: pip install Pillow")
    sys.exit(1)

ROOT   = Path(__file__).resolve().parents[2]
REFS   = ROOT / "marketing" / "flow-references"
OUT    = ROOT / "marketing" / "video-drafts" / "reels-campana" / "output"
OUT.mkdir(parents=True, exist_ok=True)

# ── Pantallas reales A55
SCR = {
    "home":      REFS / "screen-home-a55.png",
    "calendario": REFS / "screen-calendario-a55.png",
    "gastos":    REFS / "screen-gastos-a55.png",
    "ia":        REFS / "screen-ia-a55.png",
}

# ── Paleta de marca
INK       = (28,  43,  64)
BLUE      = (47, 107, 229)
CORAL     = (233, 135, 127)
WHITE     = (255, 255, 255)
PAPER     = (247, 244, 237)
MUTED     = (107, 122, 141)
DARK_NAVY = (18,  28,  44)
GREEN     = ( 72, 190, 130)

W, H  = 1080, 1920
FPS   = 30

# ── Fuentes
def _font(name: str, size: int) -> ImageFont.FreeTypeFont:
    candidates = {
        "reg":     ["C:/Windows/Fonts/segoeui.ttf",  "C:/Windows/Fonts/arial.ttf"],
        "bold":    ["C:/Windows/Fonts/segoeuib.ttf", "C:/Windows/Fonts/arialbd.ttf"],
        "display": ["C:/Windows/Fonts/georgiab.ttf", "C:/Windows/Fonts/georgia.ttf"],
        "light":   ["C:/Windows/Fonts/segoeuil.ttf", "C:/Windows/Fonts/segoeui.ttf"],
        "mono":    ["C:/Windows/Fonts/consola.ttf",  "C:/Windows/Fonts/cour.ttf"],
    }
    for path in candidates.get(name, [name]):
        if Path(path).exists():
            return ImageFont.truetype(path, size)
    return ImageFont.load_default()

# ── Helpers de texto
def _wrap(draw, text: str, fnt, max_w: int) -> list[str]:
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

def _centered_text(draw, text: str, fnt, fill, cx: int, y: int, max_w: int, gap: int = 10) -> int:
    for line in _wrap(draw, text, fnt, max_w):
        bx = draw.textbbox((0, 0), line, font=fnt)
        draw.text((cx - (bx[2]-bx[0])//2, y), line, font=fnt, fill=fill)
        y += bx[3] - bx[1] + gap
    return y

def _gradient_bg(top: tuple, bottom: tuple) -> Image.Image:
    img = Image.new("RGB", (W, H))
    px = img.load()
    for row in range(H):
        t = row / (H - 1)
        c = tuple(round(top[i]*(1-t) + bottom[i]*t) for i in range(3))
        for col in range(W):
            px[col, row] = c
    return img

def _ease_in_out(t: float) -> float:
    return t * t * (3 - 2 * t)

def _lerp(a: float, b: float, t: float) -> float:
    return a + (b - a) * t

# ── Phone frame (Samsung-style) alrededor del screenshot
def _make_phone_frame(screen_key: str, frame_w: int, frame_h: int,
                      zoom: float = 1.0, pan_y: float = 0.0) -> Image.Image:
    """
    Renderiza un frame de teléfono con la captura real adentro.
    zoom >1 amplía la captura. pan_y en [-1,1] desplaza verticalmente.
    """
    path = SCR.get(screen_key)
    if not path or not path.exists():
        # Fallback: frame vacío con gradiente
        img = Image.new("RGBA", (frame_w, frame_h), (30, 45, 70, 255))
        return img

    # Dimensiones internas de pantalla dentro del frame
    border_lr = int(frame_w * 0.055)
    border_top = int(frame_h * 0.075)
    border_bot = int(frame_h * 0.075)
    screen_w = frame_w - 2 * border_lr
    screen_h = frame_h - border_top - border_bot

    # Cargar screenshot real
    raw = Image.open(path).convert("RGB")
    raw_ratio = raw.width / raw.height
    screen_ratio = screen_w / screen_h

    if raw_ratio > screen_ratio:
        new_h = screen_h
        new_w = int(new_h * raw_ratio)
    else:
        new_w = screen_w
        new_h = int(new_w / raw_ratio)

    # Aplicar zoom
    zoomed_w = int(new_w * zoom)
    zoomed_h = int(new_h * zoom)
    resized = raw.resize((zoomed_w, zoomed_h), Image.LANCZOS)

    # Recortar centrado + pan_y
    cx = (zoomed_w - screen_w) // 2
    max_dy = (zoomed_h - screen_h) // 2
    cy = max_dy + int(pan_y * max_dy)
    cy = max(0, min(zoomed_h - screen_h, cy))
    screen_img = resized.crop((cx, cy, cx + screen_w, cy + screen_h))

    # Canvas del frame completo
    canvas = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))

    # Cuerpo del teléfono (negro con bordes redondeados)
    body = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))
    bd = ImageDraw.Draw(body)
    bd.rounded_rectangle([(0, 0), (frame_w-1, frame_h-1)], radius=int(frame_w*0.12), fill=(22, 22, 26, 255))
    canvas = Image.alpha_composite(canvas, body)

    # Pantalla (contenido real)
    screen_layer = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))
    screen_layer.paste(screen_img, (border_lr, border_top))
    # Máscara redondeada para la pantalla
    s_mask = Image.new("L", (frame_w, frame_h), 0)
    sm = ImageDraw.Draw(s_mask)
    sm.rounded_rectangle(
        [(border_lr, border_top), (border_lr + screen_w, border_top + screen_h)],
        radius=int(frame_w * 0.055), fill=255
    )
    screen_layer.putalpha(s_mask)
    canvas = Image.alpha_composite(canvas, screen_layer)

    # Notch / cámara frontal (punto)
    nd = ImageDraw.Draw(canvas)
    notch_cx = frame_w // 2
    notch_cy = int(border_top * 0.45)
    nd.ellipse([(notch_cx-14, notch_cy-7), (notch_cx+14, notch_cy+7)], fill=(10,10,12,255))

    # Botones laterales (volumen / power)
    btn_x_right = frame_w - 1
    btn_x_left  = 0
    btn_w = 5
    for by in [int(frame_h * 0.28), int(frame_h * 0.35)]:
        nd.rounded_rectangle([(btn_x_left-btn_w, by), (btn_x_left+2, by+int(frame_h*0.055))],
                             radius=3, fill=(40,40,45,255))
    nd.rounded_rectangle([(btn_x_right-2, int(frame_h*0.30)), (btn_x_right+btn_w, int(frame_h*0.30+frame_h*0.08))],
                         radius=3, fill=(40,40,45,255))

    # Borde sutil (highlight superior)
    highlight = Image.new("RGBA", (frame_w, frame_h), (0, 0, 0, 0))
    hd = ImageDraw.Draw(highlight)
    hd.rounded_rectangle([(1, 1), (frame_w-2, frame_h-2)], radius=int(frame_w*0.12),
                         outline=(80, 80, 100, 60), width=2)
    canvas = Image.alpha_composite(canvas, highlight)

    return canvas

def _paste_phone(base_img: Image.Image, screen_key: str,
                 cx: int, cy: int, fw: int, fh: int,
                 zoom: float = 1.0, pan_y: float = 0.0,
                 alpha: float = 1.0, shadow: bool = True):
    """Pega un phone frame centrado en (cx, cy) sobre base_img."""
    phone = _make_phone_frame(screen_key, fw, fh, zoom, pan_y)

    if shadow:
        # Sombra suave
        shadow_img = Image.new("RGBA", (fw + 60, fh + 60), (0, 0, 0, 0))
        s_body = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        sb = ImageDraw.Draw(s_body)
        sb.rounded_rectangle([(0, 0), (fw-1, fh-1)], radius=int(fw*0.12), fill=(0, 0, 0, 100))
        blurred = s_body.filter(ImageFilter.GaussianBlur(radius=18))
        shadow_img.paste(blurred, (30, 30))
        bx = cx - fw//2 - 30
        by = cy - fh//2 - 30
        base_img.paste(shadow_img, (bx, by), shadow_img)

    if alpha < 1.0:
        r, g, b, a = phone.split()
        a = a.point(lambda v: int(v * alpha))
        phone = Image.merge("RGBA", (r, g, b, a))

    bx = cx - fw // 2
    by = cy - fh // 2
    base_img.paste(phone, (bx, by), phone)

# ── SRT
def _srt_time(s: float) -> str:
    h = int(s // 3600); m = int((s % 3600) // 60)
    sec = int(s % 60); ms = int((s - int(s)) * 1000)
    return f"{h:02d}:{m:02d}:{sec:02d},{ms:03d}"

def _write_srt(entries: list, path: Path):
    lines = []
    for i, (s, e, txt) in enumerate(entries, 1):
        lines += [str(i), f"{_srt_time(s)} --> {_srt_time(e)}", txt, ""]
    path.write_text("\n".join(lines), encoding="utf-8")
    print(f"  SRT -> {path.name}")

# ── FFmpeg
def _frames_to_video(frames_dir: Path, out_mp4: Path, fps: int = FPS):
    cmd = [
        "ffmpeg", "-y", "-framerate", str(fps),
        "-i", str(frames_dir / "frame_%05d.png"),
        "-c:v", "libx264", "-preset", "slow", "-crf", "18",
        "-pix_fmt", "yuv420p", "-movflags", "+faststart",
        "-vf", "scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2",
        str(out_mp4),
    ]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        print("FFmpeg error:\n", r.stderr[-600:])
        raise RuntimeError("FFmpeg failed")


# ══════════════════════════════════════════════════════════════════════════════
# REEL 1 — "El chat de WhatsApp ya no da para tanto"  (30 s)
# ══════════════════════════════════════════════════════════════════════════════

def render_reel1(fps: int = FPS) -> Path:
    print("Renderizando Reel 1 — 'El chat de WhatsApp ya no da para tanto'...")
    TOTAL_S = 30.0
    srt_entries = [
        (0.0,  5.0, "¿Cuántos mensajes buscaste hoy\nsolo para encontrar una fecha?"),
        (5.0, 14.0, "Horarios, gastos, recibos...\ntodo revuelto en el mismo chat"),
        (14.0, 26.0, "CoParenting MX tiene\nun calendario para los dos hogares"),
        (26.0, 30.0, "Gratis para empezar · Google Play"),
    ]

    # Phone sizes
    PH_W, PH_H = 440, 880  # grande para escenas de app

    with tempfile.TemporaryDirectory() as tmp:
        frames_dir = Path(tmp)
        total_frames = int(TOTAL_S * fps)

        for fi in range(total_frames):
            t  = fi / fps
            cx = W // 2

            # ── Escena 1: hook WhatsApp (0–5 s) ─────────────────────────────
            if t < 5.0:
                tp = t / 5.0
                img = _gradient_bg(DARK_NAVY, (8, 18, 34))
                draw = ImageDraw.Draw(img.convert("RGBA")).im; img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                # Título gancho
                alpha_in = min(1.0, t / 0.6)
                fill_w = (int(255*alpha_in),)*3
                _centered_text(draw, "¿Cuántos mensajes buscaste\nhoy para encontrar una fecha?",
                                _font("display", 62), fill_w, cx, 140, W-100, gap=12)

                # Simulación de burbuja WhatsApp caótica
                msgs = [
                    ("right", (220,248,198), "Mañana llevas a Sofía a la cita"),
                    ("left",  WHITE,          "¿Cuál cita? Nadie me avisó"),
                    ("right", (220,248,198), "Te lo mandé el martes 🙄"),
                    ("left",  WHITE,          "No aparece nada aquí"),
                    ("right", (220,248,198), "Busca entre los 400 mensajes"),
                    ("left",  WHITE,          "¿Y el recibo del dentista?"),
                    ("right", (220,248,198), "$850 MXN · lo subí hace 3 sem"),
                    ("left",  WHITE,          "Aquí no hay nada 😤"),
                ]
                scroll = int(tp * 180)
                my = 460 - scroll
                for side, color, text in msgs:
                    bw = 640
                    fnt = _font("reg", 32)
                    lines = _wrap(draw, text, fnt, bw - 24)
                    bh = len(lines) * 44 + 20
                    bx2 = (W - 80 - bw) if side == "right" else 80
                    if 350 < my < 1500:
                        draw.rounded_rectangle([(bx2, my), (bx2+bw, my+bh)], radius=14, fill=(*color[:3], 230))
                        ty2 = my + 10
                        for ln in lines:
                            draw.text((bx2+12, ty2), ln, font=fnt, fill=(17,27,29))
                            ty2 += 44
                    my += bh + 10

                # Fade-out hacia el final
                if tp > 0.75:
                    fade = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.75)/0.25)))
                    img = Image.alpha_composite(img, fade)
                    draw = ImageDraw.Draw(img)

            # ── Escena 2: caos de tarjetas (5–14 s) ─────────────────────────
            elif t < 14.0:
                tp = (t - 5.0) / 9.0
                img = _gradient_bg(DARK_NAVY, (10, 20, 38))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                _centered_text(draw, "Todo revuelto\nen el mismo chat",
                                _font("display", 70), WHITE, cx, 130, W-100, gap=12)

                # Tarjetas flotantes con leve parallax
                items = [
                    (90,  420, BLUE,          "📅 Fechas de entrega",  "¿Cuándo exactamente?"),
                    (480, 540, CORAL,          "💰 Recibo del dentista", "$850 MXN"),
                    (70,  680, (90,160,90),    "🏫 Horario escolar",    "Lunes 7:00 am"),
                    (450, 800, (160,100,180),  "🩺 Cita pediatra",      "Dr. López · 15:00"),
                    (100, 940, (180,140,60),   "✈️ Viaje vacaciones",   "15 de diciembre"),
                    (460,1060, MUTED,          "📸 Recibo ropa",        "adjunto perdido"),
                ]
                for bx2, by2, color, lbl, val in items:
                    # Entrada escalonada
                    delay = (bx2 + by2) / 1800.0
                    card_a = max(0.0, min(1.0, (tp - delay) / 0.25))
                    if card_a > 0:
                        ca = int(200 * card_a)
                        draw.rounded_rectangle([(bx2, by2), (bx2+420, by2+110)],
                                               radius=18, fill=(*color[:3], ca))
                        fa = int(255 * card_a)
                        draw.text((bx2+16, by2+14), lbl,  font=_font("bold", 32), fill=(fa,fa,fa))
                        draw.text((bx2+16, by2+58), val,  font=_font("reg",  32), fill=(min(fa, int(PAPER[0])), min(fa, int(PAPER[1])), min(fa, int(PAPER[2]))))

                sub = "Horarios · gastos · recibos · citas\ntodo en el mismo hilo de WhatsApp"
                _centered_text(draw, sub, _font("reg", 36), MUTED, cx, 1250, W-100, gap=8)

                # Fade-out
                if tp > 0.85:
                    fade = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.85)/0.15)))
                    img = Image.alpha_composite(img, fade)
                    draw = ImageDraw.Draw(img)

            # ── Escena 3: app solución con phone frame real (14–26 s) ────────
            elif t < 26.0:
                tp = (t - 14.0) / 12.0
                img = _gradient_bg((12, 24, 50), DARK_NAVY)
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                # Título
                fade_in = min(1.0, tp / 0.2)
                fc = (int(255*fade_in),)*3
                _centered_text(draw, "Una agenda para\nlos dos hogares",
                                _font("display", 72), fc, cx, 110, W-100, gap=12)

                # Phone con captura real de calendario
                # Zoom cinematográfico: empieza lejos, acerca despacio
                zoom_v = _lerp(1.05, 1.25, _ease_in_out(min(1.0, tp * 1.5)))
                pan_v  = _lerp(0.0, -0.3, _ease_in_out(min(1.0, tp * 1.5)))
                phone_alpha = min(1.0, tp / 0.25)

                _paste_phone(img, "calendario", cx, 1020,
                             PH_W, PH_H, zoom=zoom_v, pan_y=pan_v,
                             alpha=phone_alpha, shadow=True)

                # Chips de features (aparecen progresivamente)
                chips = [
                    (0.3, BLUE,  "📅 Calendario compartido"),
                    (0.5, GREEN, "💰 Gastos con recibo"),
                    (0.7, CORAL, "🤖 Asistente de IA"),
                ]
                for delay, color, label in chips:
                    chip_a = max(0.0, min(1.0, (tp - delay) / 0.2))
                    if chip_a > 0:
                        # Chip debajo del teléfono (no hay espacio arriba)
                        pass

                # Tagline bottom
                _centered_text(draw, "Sin anuncios · Gratis para empezar",
                                _font("reg", 36), MUTED, cx, 1760, W-100)

                # Fade-out
                if tp > 0.88:
                    fade = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.88)/0.12)))
                    img = Image.alpha_composite(img, fade)
                    draw = ImageDraw.Draw(img)

            # ── Escena 4: CTA + home screen (26–30 s) ────────────────────────
            else:
                tp = (t - 26.0) / 4.0
                img = _gradient_bg(DARK_NAVY, (8, 16, 34))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade_in = min(1.0, tp / 0.3)
                fc = (int(255*fade_in),)*3

                _centered_text(draw, "CoParenting MX", _font("display", 80),
                                (fc[0], fc[1], fc[2]), cx, 220, W-80)
                _centered_text(draw, "Gratis para empezar",
                                _font("reg", 46), CORAL, cx, 365, W-80)

                # Phone con home screen real
                _paste_phone(img, "home", cx, 1000, PH_W, PH_H,
                             zoom=1.0, pan_y=0.0, alpha=min(1.0, tp/0.4))

                # Google Play badge
                badge_alpha = min(1.0, max(0.0, (tp-0.4)/0.3))
                if badge_alpha > 0:
                    bx2, by2, bw2, bh2 = cx-280, 1700, 560, 130
                    ba = int(240 * badge_alpha)
                    draw.rounded_rectangle([(bx2, by2), (bx2+bw2, by2+bh2)],
                                           radius=20, fill=(255,255,255, ba))
                    fa2 = int(255*badge_alpha)
                    draw.text((bx2+40, by2+15), "▶", font=_font("bold", 64), fill=(1,135,134))
                    draw.text((bx2+120, by2+14), "Google Play", font=_font("bold", 40), fill=(17,27,29))
                    draw.text((bx2+120, by2+60), "Disponible en",font=_font("reg", 32), fill=(80,80,80))

            frame_path = Path(tmp) / f"frame_{fi:05d}.png"
            img.convert("RGB").save(frame_path, "PNG")

        out_mp4 = OUT / "reel-1-whatsapp.mp4"
        _frames_to_video(Path(tmp), out_mp4, fps)

    _write_srt(srt_entries, OUT / "reel-1-whatsapp.srt")
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ══════════════════════════════════════════════════════════════════════════════
# REEL 2 — "3 cosas que sí ayudan al coordinar"  (30 s)
# ══════════════════════════════════════════════════════════════════════════════

def render_reel2(fps: int = FPS) -> Path:
    print("Renderizando Reel 2 — '3 cosas que sí ayudan al coordinar'...")
    TOTAL_S = 30.0
    srt_entries = [
        (0.0,  4.0, "3 cosas que hacen la coordinación\nmucho más fácil"),
        (4.0, 12.0, "1 · Un calendario que ambos vean"),
        (12.0, 20.0,"2 · Gastos con recibo y balance claro"),
        (20.0, 27.0,"3 · Mensajes en tono constructivo"),
        (27.0, 30.0,"Todo esto en CoParenting MX · Gratis"),
    ]

    PH_W, PH_H = 400, 800

    tips = [
        ("1", "Un calendario\nque ambos vean",   "Mismas fechas para los dos,\nen tiempo real.",
         BLUE,  "calendario", (4.0, 12.0)),
        ("2", "Gastos con recibo\ny balance claro", "Sin discusiones por cuentas.\nTodo documentado.",
         CORAL, "gastos",    (12.0, 20.0)),
        ("3", "Mensajes en tono\nconstructivo",   "La IA te ayuda a redactar\nsin generar conflicto.",
         GREEN, "ia",        (20.0, 27.0)),
    ]

    with tempfile.TemporaryDirectory() as tmp:
        total_frames = int(TOTAL_S * fps)

        for fi in range(total_frames):
            t  = fi / fps
            cx = W // 2

            # ── Hook (0–4 s) ─────────────────────────────────────────────────
            if t < 4.0:
                tp = t / 4.0
                img = _gradient_bg(DARK_NAVY, (10, 20, 40))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                # Título
                fade = min(1.0, t / 0.5)
                fc = (int(255*fade),)*3
                _centered_text(draw, "3 cosas que hacen\nla coordinación\nmucho más fácil",
                                _font("display", 74), fc, cx, 400, W-100, gap=14)

                # Tres círculos numerados
                for i in range(3):
                    cx2 = cx - 240 + i * 240
                    cy2 = 820
                    r2  = 80
                    delay = i * 0.15
                    dot_a = max(0.0, min(1.0, (tp - delay) / 0.2))
                    da = int(200 * dot_a)
                    draw.ellipse([(cx2-r2, cy2-r2), (cx2+r2, cy2+r2)], fill=(35, 55, 85, da))
                    nb = draw.textbbox((0,0), str(i+1), font=_font("bold", 70))
                    fa = int(255 * dot_a)
                    draw.text((cx2 - (nb[2]-nb[0])//2, cy2 - (nb[3]-nb[1])//2 - 4),
                              str(i+1), font=_font("bold", 70), fill=(fa, fa, fa))

                sub = "Si coordinás la crianza entre dos casas,\nesto te va a servir."
                sub_a = max(0.0, min(1.0, (tp - 0.5) / 0.3))
                _centered_text(draw, sub, _font("reg", 38),
                                (int(MUTED[0]*sub_a), int(MUTED[1]*sub_a), int(MUTED[2]*sub_a)),
                                cx, 1050, W-100, gap=10)

                if tp > 0.8:
                    fade2 = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.8)/0.2)))
                    img = Image.alpha_composite(img, fade2); draw = ImageDraw.Draw(img)

            # ── Tips (4–27 s) ────────────────────────────────────────────────
            elif t < 27.0:
                # Determinar tip activo
                tip_idx = 0 if t < 12.0 else (1 if t < 20.0 else 2)
                num, title, desc, color, screen_key, (ts, te) = tips[tip_idx]
                tp = (t - ts) / (te - ts)

                img = _gradient_bg(DARK_NAVY, (10, 22, 42))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                # Contador arriba
                for i in range(3):
                    bx2 = cx - 190 + i * 190
                    by2 = 80
                    r2  = 44
                    active = (i == tip_idx)
                    done   = (i < tip_idx)
                    bg = color if active else ((72, 190, 130) if done else (35, 52, 78))
                    draw.ellipse([(bx2-r2, by2-r2), (bx2+r2, by2+r2)], fill=bg)
                    nb = draw.textbbox((0,0), str(i+1), font=_font("bold", 44))
                    draw.text((bx2 - (nb[2]-nb[0])//2, by2 - (nb[3]-nb[1])//2 - 2),
                              str(i+1), font=_font("bold", 44), fill=WHITE)

                # Número grande del tip
                fade_num = min(1.0, tp / 0.2)
                num_col = tuple(int(c * 0.6) for c in color[:3])
                draw.text((cx - 60, 190), num, font=_font("display", 160), fill=(*num_col, int(200*fade_num)))

                # Título
                _centered_text(draw, title, _font("display", 74), WHITE, cx, 390, W-80, gap=12)
                _centered_text(draw, desc,  _font("reg",  42), MUTED, cx, 590, W-100, gap=10)

                # Phone frame con captura real
                zoom_v = _lerp(1.1, 1.3, _ease_in_out(min(1.0, tp * 1.2)))
                phone_alpha = min(1.0, (tp) / 0.3)
                _paste_phone(img, screen_key, cx, 1140,
                             PH_W, PH_H, zoom=zoom_v, pan_y=0.0,
                             alpha=phone_alpha, shadow=True)

                # Fade-out al cambiar tip
                if tp > 0.85:
                    fade2 = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.85)/0.15)))
                    img = Image.alpha_composite(img, fade2); draw = ImageDraw.Draw(img)

            # ── CTA (27–30 s) ────────────────────────────────────────────────
            else:
                tp = (t - 27.0) / 3.0
                img = _gradient_bg(DARK_NAVY, (8, 18, 36))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade = min(1.0, tp / 0.4)
                fc = (int(255*fade),)*3
                _centered_text(draw, "Todo esto en\nCoParenting MX", _font("display", 70),
                                fc, cx, 400, W-80, gap=12)
                _centered_text(draw, "Link en bio · Gratis para empezar",
                                _font("reg", 44), CORAL, cx, 680, W-80)

                _paste_phone(img, "home", cx, 1180, PH_W, PH_H,
                             zoom=1.0, alpha=min(1.0, tp/0.5))

            frame_path = Path(tmp) / f"frame_{fi:05d}.png"
            img.convert("RGB").save(frame_path, "PNG")

        out_mp4 = OUT / "reel-2-tres-cosas.mp4"
        _frames_to_video(Path(tmp), out_mp4, fps)

    _write_srt(srt_entries, OUT / "reel-2-tres-cosas.srt")
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ══════════════════════════════════════════════════════════════════════════════
# REEL 3 — "Cómo escribirle sin pelear"  (30 s)
# ══════════════════════════════════════════════════════════════════════════════

def render_reel3(fps: int = FPS) -> Path:
    print("Renderizando Reel 3 — 'Cómo escribirle sin pelear'...")
    TOTAL_S = 30.0
    srt_entries = [
        (0.0,  4.0, "Antes de mandar ese mensaje..."),
        (4.0, 18.0, "El Asistente de IA reescribe\ntu mensaje en tono constructivo"),
        (18.0, 24.0,"Ayuda a redactar. No sustituye\nasesoría profesional."),
        (24.0, 30.0,"Descarga CoParenting MX · Gratis"),
    ]

    MSG_BEFORE = "Otra vez llegas tarde\ny los niños te esperan.\n¡Siempre lo mismo! 😤"
    MSG_AFTER  = "Hola, quiero comentarte que\nel horario acordado es importante\npara la rutina de los niños.\n¿Podemos confirmarlo para esta semana?"

    PH_W, PH_H = 440, 880

    with tempfile.TemporaryDirectory() as tmp:
        total_frames = int(TOTAL_S * fps)

        for fi in range(total_frames):
            t  = fi / fps
            cx = W // 2

            # ── Hook: mensaje "antes" (0–4 s) ─────────────────────────────────
            if t < 4.0:
                tp = t / 4.0
                img = _gradient_bg(DARK_NAVY, (30, 12, 12))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade = min(1.0, t / 0.5)
                fc = (int(255*fade),)*3
                _centered_text(draw, "Antes de mandar\nese mensaje...",
                                _font("display", 74), fc, cx, 180, W-80, gap=12)

                # Burbuja roja (mensaje tenso)
                bx2, by2, bw2 = 80, 500, W-160
                fnt = _font("reg", 40)
                lines = _wrap(draw, MSG_BEFORE, fnt, bw2 - 32)
                bh2 = len(lines) * 54 + 36
                bubble_a = max(0.0, min(1.0, (tp - 0.1) / 0.3))
                draw.rounded_rectangle([(bx2, by2), (bx2+bw2, by2+bh2)],
                                       radius=24, fill=(int(190*bubble_a), int(45*bubble_a), int(45*bubble_a), int(230*bubble_a)))
                ty2 = by2 + 18
                for ln in lines:
                    fa = int(255 * bubble_a)
                    draw.text((bx2+16, ty2), ln, font=fnt, fill=(fa,fa,fa))
                    ty2 += 54

                # Botón "ENVIAR" amenazante
                btn_a = max(0.0, min(1.0, (tp - 0.3) / 0.2))
                if btn_a > 0:
                    draw.rounded_rectangle([(cx-220, by2+bh2+28), (cx+220, by2+bh2+96)],
                                           radius=22, fill=(int(210*btn_a), int(60*btn_a), int(60*btn_a)))
                    draw.text((cx-100, by2+bh2+42), "ENVIAR  ▶",
                              font=_font("bold", 38), fill=(int(255*btn_a),)*3)

                # "Respira."
                resp_a = max(0.0, min(1.0, (tp - 0.6) / 0.3))
                _centered_text(draw, "Respira.", _font("display", 90),
                                (int(CORAL[0]*resp_a), int(CORAL[1]*resp_a), int(CORAL[2]*resp_a)),
                                cx, 1050, W-80)

                if tp > 0.82:
                    fade2 = Image.new("RGBA", (W, H), (18, 10, 10, int(255*(tp-0.82)/0.18)))
                    img = Image.alpha_composite(img, fade2); draw = ImageDraw.Draw(img)

            # ── Demo IA con phone frame real (4–18 s) ───────────────────────
            elif t < 18.0:
                tp = (t - 4.0) / 14.0
                img = _gradient_bg(DARK_NAVY, (10, 24, 44))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade = min(1.0, tp / 0.2)
                fc = (int(255*fade),)*3
                _centered_text(draw, "El Asistente de IA\nreescribe tu mensaje",
                                _font("display", 68), fc, cx, 100, W-100, gap=10)

                # Phone con pantalla IA real
                zoom_v = _lerp(1.05, 1.3, _ease_in_out(min(1.0, tp * 0.9)))
                pan_v  = _lerp(0.1, -0.4, _ease_in_out(min(1.0, tp * 0.9)))
                _paste_phone(img, "ia", cx, 970,
                             PH_W, PH_H, zoom=zoom_v, pan_y=pan_v,
                             alpha=min(1.0, tp/0.2))

                # Overlay: "Reclamo → Propuesta" (aparece en la segunda mitad)
                if tp > 0.5:
                    ov_a = min(1.0, (tp - 0.5) / 0.25)
                    bx2, by2 = 60, 1620
                    draw.rounded_rectangle([(bx2, by2), (W-60, by2+140)],
                                           radius=20, fill=(*GREEN[:3], int(200*ov_a)))
                    fa = int(255*ov_a)
                    _centered_text(draw, "✓ De reclamo a propuesta constructiva",
                                   _font("bold", 38), (fa,fa,fa), cx, by2+45, W-120)

                if tp > 0.88:
                    fade2 = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.88)/0.12)))
                    img = Image.alpha_composite(img, fade2); draw = ImageDraw.Draw(img)

            # ── Disclaimer (18–24 s) ───────────────────────────────────────
            elif t < 24.0:
                tp = (t - 18.0) / 6.0
                img = _gradient_bg(DARK_NAVY, (12, 24, 46))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade = min(1.0, tp / 0.3)
                fc = (int(255*fade),)*3
                draw.rounded_rectangle([(60, 400), (W-60, 980)],
                                       radius=28, fill=(25, 42, 68, int(220*fade)))
                _centered_text(draw, "Una herramienta\nde escritura.", _font("display", 74),
                                fc, cx, 450, W-100, gap=12)
                _centered_text(draw,
                    "Ayuda a redactar mensajes en tono neutral.\n\n"
                    "No sustituye asesoría legal,\npsicológica ni mediación profesional.",
                    _font("reg", 38), MUTED, cx, 680, W-120, gap=10)

                if tp > 0.84:
                    fade2 = Image.new("RGBA", (W, H), (18, 28, 44, int(255*(tp-0.84)/0.16)))
                    img = Image.alpha_composite(img, fade2); draw = ImageDraw.Draw(img)

            # ── CTA (24–30 s) ──────────────────────────────────────────────
            else:
                tp = (t - 24.0) / 6.0
                img = _gradient_bg(DARK_NAVY, (8, 18, 36))
                img = img.convert("RGBA"); draw = ImageDraw.Draw(img)

                fade = min(1.0, tp / 0.35)
                fc = (int(255*fade),)*3
                _centered_text(draw, "CoParenting MX", _font("display", 80), fc, cx, 190, W-80)
                _centered_text(draw, "Descarga gratis en Google Play",
                                _font("reg", 44), CORAL, cx, 335, W-80)

                _paste_phone(img, "home", cx, 1050, PH_W, PH_H,
                             zoom=1.0, alpha=min(1.0, tp/0.4))

                draw.text((cx - 170, 1800), "Link en bio 👆",
                          font=_font("bold", 46), fill=MUTED)

            frame_path = Path(tmp) / f"frame_{fi:05d}.png"
            img.convert("RGB").save(frame_path, "PNG")

        out_mp4 = OUT / "reel-3-mensaje-ia.mp4"
        _frames_to_video(Path(tmp), out_mp4, fps)

    _write_srt(srt_entries, OUT / "reel-3-mensaje-ia.srt")
    print(f"  MP4 → {out_mp4}")
    return out_mp4


# ── Entry point
REGISTRY = {"reel-1": render_reel1, "reel-2": render_reel2, "reel-3": render_reel3}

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
