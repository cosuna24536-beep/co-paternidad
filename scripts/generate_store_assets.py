import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"
UPLOADS_DIR = r"C:\Users\Cesar\.gemini\antigravity\brain\a3d2bce8-1701-4c0b-9d16-778e6c723333\.user_uploaded"

mockup_3d_path = os.path.join(UPLOADS_DIR, "media_1794051385895_4f535c63.png")

# 1. GENERAR FEATURE GRAPHIC 1024x500
def create_feature_graphic():
    w, h = 1024, 500
    base = Image.new("RGBA", (w, h), (10, 17, 40, 255))
    draw = ImageDraw.Draw(base)

    # Fondo con degradado suave
    for y in range(h):
        r = int(10 + (22 - 10) * (y / h))
        g = int(17 + (38 - 17) * (y / h))
        b = int(40 + (74 - 40) * (y / h))
        draw.line([(0, y), (w, y)], fill=(r, g, b, 255))

    # Cargar y colocar Mockup 3D a la derecha
    if os.path.exists(mockup_3d_path):
        mockup = Image.open(mockup_3d_path).convert("RGBA")
        # Mantener proporción para que quepa en altura ~460px
        mw, mh = mockup.size
        target_h = 470
        target_w = int(mw * (target_h / mh))
        mockup_resized = mockup.resize((target_w, target_h), Image.Resampling.LANCZOS)
        
        # Posicionar a la derecha
        pos_x = w - target_w + 20
        pos_y = (h - target_h) // 2
        base.paste(mockup_resized, (pos_x, pos_y), mockup_resized)

    # Cargar o dibujar textos y elementos a la izquierda
    # Intentar cargar fuentes del sistema
    try:
        font_title = ImageFont.truetype("arialbd.ttf", 46)
        font_sub = ImageFont.truetype("arial.ttf", 22)
        font_badge = ImageFont.truetype("arialbd.ttf", 18)
    except:
        font_title = ImageFont.load_default()
        font_sub = ImageFont.load_default()
        font_badge = ImageFont.load_default()

    # Logo / Icono
    icon_path = os.path.join(ASSETS_DIR, "01_icono_512x512.png")
    if os.path.exists(icon_path):
        icon = Image.open(icon_path).convert("RGBA").resize((70, 70), Image.Resampling.LANCZOS)
        # Esquinas redondeadas
        mask = Image.new("L", (70, 70), 0)
        draw_mask = ImageDraw.Draw(mask)
        draw_mask.rounded_rectangle([(0, 0), (70, 70)], radius=16, fill=255)
        base.paste(icon, (60, 60), mask)

    draw.text((145, 75), "CoParenting MX", font=font_title, fill=(255, 255, 255, 255))
    draw.text((60, 160), "La app líder para crianza compartida\nsin conflictos entre dos hogares.", font=font_sub, fill=(200, 215, 245, 255))

    # Badges de características
    badges = [
        ("📅 Calendario & Festivos con Prioridad", (24, 49, 83), (96, 165, 250)),
        ("💰 Gastos Transparentes y Balances 50/50", (24, 49, 83), (52, 211, 153)),
        ("🤖 Mediador Asistido por IA (Método BIFF)", (38, 30, 74), (192, 132, 252)),
        ("📄 Peritaje PDF con Firma Criptográfica SHA-256", (45, 35, 20), (251, 191, 36))
    ]

    by = 240
    for text, bg_col, text_col in badges:
        # Dibujar capsula
        draw.rounded_rectangle([(60, by), (530, by + 40)], radius=12, fill=bg_col)
        draw.text((80, by + 10), text, font=font_badge, fill=text_col)
        by += 52

    out_fg = os.path.join(ASSETS_DIR, "02_grafico_funciones_1024x500.png")
    base.convert("RGB").save(out_fg, "PNG", quality=95)
    print(f"Feature graphic guardado en: {out_fg}")

create_feature_graphic()

