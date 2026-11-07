import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUTPUT_DIR = r"D:\03_Proyectos\co-paternidad\marketing"
DOCS_ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"
ARTIFACTS_DIR = r"C:\Users\Cesar\.gemini\antigravity\brain\a3d2bce8-1701-4c0b-9d16-778e6c723333"
MOCKUP_PATH = os.path.join(ARTIFACTS_DIR, ".user_uploaded", "media_1794062417580_d172bfe4.png")
ICON_PATH = os.path.join(DOCS_ASSETS_DIR, "01_icono_512x512.png")
GOOGLE_PLAY_BADGE = r"D:\03_Proyectos\co-paternidad\marketing\landing\assets\badge-google-play.png"

W, H = 1080, 1350

# Tipografías Segoe UI de Windows
font_bold_title = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 36)
font_bold_large = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 30)
font_bold_cta = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 26)
font_bold_card = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 17)
font_bold_tag = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 14)
font_regular_body = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 17)
font_regular_desc = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 14)
font_regular_footer = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 13)

# Funciones de dibujo de íconos vectoriales nítidos
def draw_icon_box(draw, x, y, size, bg_rgba, icon_type, icon_color):
    r = 8
    draw.rounded_rectangle([(x, y), (x + size, y + size)], radius=r, fill=bg_rgba, outline=icon_color, width=1)
    
    cx, cy = x + size // 2, y + size // 2
    
    if icon_type == "calendar":
        draw.rounded_rectangle([(cx - 8, cy - 7), (cx + 8, cy + 8)], radius=2, outline=icon_color, width=2)
        draw.line([(cx - 8, cy - 2), (cx + 8, cy - 2)], fill=icon_color, width=1)
        draw.line([(cx - 5, cy - 10), (cx - 5, cy - 7)], fill=icon_color, width=2)
        draw.line([(cx + 5, cy - 10), (cx + 5, cy - 7)], fill=icon_color, width=2)
        draw.rectangle([(cx - 4, cy + 1), (cx - 2, cy + 3)], fill=icon_color)
        draw.rectangle([(cx + 2, cy + 1), (cx + 4, cy + 3)], fill=icon_color)
        draw.rectangle([(cx - 1, cy + 4), (cx + 1, cy + 6)], fill=icon_color)

    elif icon_type == "ai":
        points = [
            (cx, cy - 10), (cx + 3, cy - 3), (cx + 10, cy),
            (cx + 3, cy + 3), (cx, cy + 10), (cx - 3, cy + 3),
            (cx - 10, cy), (cx - 3, cy - 3)
        ]
        draw.polygon(points, fill=icon_color)
        draw.ellipse([(cx + 6, cy - 8), (cx + 8, cy - 6)], fill=icon_color)

    elif icon_type == "money":
        draw.ellipse([(cx - 8, cy - 8), (cx + 8, cy + 8)], outline=icon_color, width=2)
        draw.line([(cx, cy - 6), (cx, cy + 6)], fill=icon_color, width=2)
        draw.arc([(cx - 4, cy - 5), (cx + 4, cy - 1)], start=90, end=270, fill=icon_color, width=2)
        draw.arc([(cx - 4, cy - 1), (cx + 4, cy + 4)], start=270, end=90, fill=icon_color, width=2)

    elif icon_type == "shield":
        points = [
            (cx - 8, cy - 8), (cx + 8, cy - 8),
            (cx + 8, cy + 1), (cx, cy + 9),
            (cx - 8, cy + 1)
        ]
        draw.polygon(points, outline=icon_color, fill=bg_rgba)
        draw.rounded_rectangle([(cx - 3, cy - 1), (cx + 3, cy + 4)], radius=1, fill=icon_color)
        draw.arc([(cx - 2, cy - 5), (cx + 2, cy)], start=180, end=0, fill=icon_color, width=1)

    elif icon_type == "doc":
        draw.rounded_rectangle([(cx - 7, cy - 8), (cx + 7, cy + 8)], radius=2, outline=icon_color, width=2)
        draw.line([(cx - 4, cy - 4), (cx + 4, cy - 4)], fill=icon_color, width=1)
        draw.line([(cx - 4, cy), (cx + 4, cy)], fill=icon_color, width=1)
        draw.line([(cx - 4, cy + 4), (cx + 1, cy + 4)], fill=icon_color, width=1)

    elif icon_type == "theme":
        draw.ellipse([(cx - 7, cy - 7), (cx + 7, cy + 7)], outline=icon_color, width=2)
        draw.pieslice([(cx - 7, cy - 7), (cx + 7, cy + 7)], start=90, end=270, fill=icon_color)

def draw_check_circle(draw, cx, cy, radius, color):
    draw.ellipse([(cx - radius, cy - radius), (cx + radius, cy + radius)], fill=color)
    draw.line([(cx - 5, cy), (cx - 2, cy + 4), (cx + 5, cy - 4)], fill=(255, 255, 255), width=2)

def generate_flyer():
    flyer = Image.new("RGBA", (W, H), (10, 16, 38, 255))
    draw = ImageDraw.Draw(flyer)

    for y in range(H):
        ratio = y / H
        r = int(12 * (1 - ratio) + 6 * ratio)
        g = int(22 * (1 - ratio) + 11 * ratio)
        b = int(48 * (1 - ratio) + 26 * ratio)
        draw.line([(0, y), (W, y)], fill=(r, g, b, 255))

    glow_layer = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow_layer)
    gdraw.ellipse([W//2 - 260, 360, W//2 + 260, 780], fill=(37, 99, 235, 80))
    gdraw.ellipse([80, 180, 420, 480], fill=(124, 58, 237, 40))
    gdraw.ellipse([W - 320, 380, W + 80, 760], fill=(14, 165, 233, 45))
    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(75))
    flyer = Image.alpha_composite(flyer, glow_layer)
    draw = ImageDraw.Draw(flyer)

    if os.path.exists(ICON_PATH):
        icon = Image.open(ICON_PATH).convert("RGBA").resize((72, 72), Image.Resampling.LANCZOS)
        mask = Image.new("L", (72, 72), 0)
        ImageDraw.Draw(mask).rounded_rectangle([(0, 0), (72, 72)], radius=16, fill=255)
        flyer.paste(icon, (54, 42), mask)

    draw.text((140, 42), "CoParenting MX", font=font_bold_large, fill=(255, 255, 255, 255))
    draw.text((142, 82), "Crianza Compartida en Armonía", font=font_regular_desc, fill=(148, 163, 184, 255))

    badge_w, badge_h = 240, 38
    bx = W - 54 - badge_w
    by = 56
    pill = Image.new("RGBA", (badge_w, badge_h), (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(pill)
    pdraw.rounded_rectangle([(0, 0), (badge_w, badge_h)], radius=19, fill=(30, 58, 138, 200), outline=(59, 130, 246, 230), width=1)
    flyer.alpha_composite(pill, (bx, by))
    draw.ellipse([(bx + 18, by + 12), (bx + 30, by + 24)], fill=(250, 204, 21, 255))
    draw.text((bx + 38, by + 9), "Oficial en Google Play", font=font_bold_tag, fill=(224, 242, 254, 255))

    tag_hook = "ORGANIZACIÓN FAMILIAR PARA PADRES Y MADRES EN DOS HOGARES"
    draw.text((54, 136), tag_hook, font=font_bold_tag, fill=(56, 189, 248, 255))

    draw.text((54, 164), "¿Dificultades para coordinar custodia o gastos?", font=font_bold_title, fill=(248, 250, 252, 255))
    draw.text((54, 214), "Coordina la crianza de tus hijos en paz.", font=font_bold_title, fill=(96, 165, 250, 255))

    desc_hero = (
        "CoParenting MX sustituye los mensajes confusos y los desacuerdos por un calendario\n"
        "sincronizado, cuentas 50/50 transparentes y mediación asistida por Inteligencia Artificial."
    )
    draw.text((54, 274), desc_hero, font=font_regular_body, fill=(203, 213, 225, 255))

    mockup_box_y = 352
    if os.path.exists(MOCKUP_PATH):
        mockup = Image.open(MOCKUP_PATH).convert("RGBA")
        mw, mh = mockup.size
        target_w = 460
        target_h = int(mh * (target_w / mw))
        mockup_res = mockup.resize((target_w, target_h), Image.Resampling.LANCZOS)

        shadow = Image.new("RGBA", (target_w, target_h), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).ellipse([30, target_h - 60, target_w - 30, target_h + 10], fill=(0, 0, 0, 180))
        shadow = shadow.filter(ImageFilter.GaussianBlur(22))

        pos_mockup_x = (W - target_w) // 2 + 10
        flyer.alpha_composite(shadow, (pos_mockup_x, mockup_box_y + 10))
        flyer.paste(mockup_res, (pos_mockup_x, mockup_box_y), mockup_res)

    def render_floating_card(x, y, w, h, icon_type, title, subtitle, stroke_color, bg_color):
        card = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        cdraw = ImageDraw.Draw(card)
        cdraw.rounded_rectangle([(0, 0), (w, h)], radius=16, fill=(15, 23, 42, 230), outline=stroke_color, width=1)
        flyer.alpha_composite(card, (x, y))

        draw_icon_box(draw, x + 14, y + 15, 34, bg_color, icon_type, stroke_color)
        draw.text((x + 58, y + 14), title, font=font_bold_card, fill=(248, 250, 252, 255))
        draw.text((x + 58, y + 38), subtitle, font=font_regular_desc, fill=(148, 163, 184, 255))

    card_w = 265
    card_h = 68
    render_floating_card(42, 380, card_w, card_h, "calendar", "Calendario de Turnos", "Semanas y días festivos", (59, 130, 246, 255), (30, 58, 138, 140))
    render_floating_card(42, 490, card_w, card_h, "ai", "Mediador con IA", "Mensajes en tono neutro (BIFF)", (168, 85, 247, 255), (88, 28, 135, 140))
    render_floating_card(42, 600, card_w, card_h, "money", "Cuentas Transparentes", "Gastos 50/50 y comprobantes", (34, 197, 94, 255), (20, 83, 45, 140))

    rx = W - 42 - card_w
    render_floating_card(rx, 395, card_w, card_h, "shield", "Privacidad Total", "Cifrado estricto sin anuncios", (245, 158, 11, 255), (120, 53, 15, 140))
    render_floating_card(rx, 505, card_w, card_h, "doc", "Validez Verificable", "Reportes firmados SHA-256", (14, 165, 233, 255), (12, 74, 110, 140))
    render_floating_card(rx, 615, card_w, card_h, "theme", "Modo Claro y Oscuro", "Lectura cómoda día y noche", (236, 72, 153, 255), (131, 24, 67, 140))

    pill_bar_y = 835
    pill_bar_w = (W - 84 - 24) // 3
    pill_bar_h = 135

    pillars = [
        ("Calendario y Custodia", "Visualiza quién tiene a los niños cada semana y en vacaciones. Sin dudas ni traslados olvidados.", (37, 99, 235)),
        ("Cero Deudas Ocultas", "Registra compras escolares o médicas con ticket adjunto. Saldo transparente y balance automático.", (16, 185, 129)),
        ("Comunicación Sana", "La IA detecta tonos agresivos y propone respuestas constructivas enfocadas en los hijos.", (147, 51, 234))
    ]

    for idx, (p_title, p_desc, p_accent) in enumerate(pillars):
        px = 42 + idx * (pill_bar_w + 12)
        p_card = Image.new("RGBA", (pill_bar_w, pill_bar_h), (0, 0, 0, 0))
        pcdraw = ImageDraw.Draw(p_card)
        pcdraw.rounded_rectangle([(0, 0), (pill_bar_w, pill_bar_h)], radius=16, fill=(18, 28, 54, 215), outline=(42, 60, 96, 220), width=1)
        pcdraw.rounded_rectangle([(18, 14), (60, 18)], radius=2, fill=(*p_accent, 255))
        flyer.alpha_composite(p_card, (px, pill_bar_y))

        draw.text((px + 18, pill_bar_y + 30), p_title, font=font_bold_card, fill=(255, 255, 255, 255))
        words = p_desc.split(" ")
        lines = []
        cur_line = ""
        for w in words:
            test_line = f"{cur_line} {w}".strip()
            bbox = font_regular_desc.getbbox(test_line)
            if (bbox[2] - bbox[0]) < (pill_bar_w - 36):
                cur_line = test_line
            else:
                lines.append(cur_line)
                cur_line = w
        if cur_line:
            lines.append(cur_line)

        for l_idx, line in enumerate(lines[:3]):
            draw.text((px + 18, pill_bar_y + 60 + l_idx * 20), line, font=font_regular_desc, fill=(148, 163, 184, 255))

    cta_y = 1000
    cta_h = 195
    cta_w = W - 84

    cta_card = Image.new("RGBA", (cta_w, cta_h), (0, 0, 0, 0))
    cdraw = ImageDraw.Draw(cta_card)
    for cx in range(cta_w):
        rt = cx / cta_w
        cr = int(30 * (1 - rt) + 15 * rt)
        cg = int(64 * (1 - rt) + 38 * rt)
        cb = int(175 * (1 - rt) + 130 * rt)
        cdraw.line([(cx, 0), (cx, cta_h)], fill=(cr, cg, cb, 240))

    cta_mask = Image.new("L", (cta_w, cta_h), 0)
    ImageDraw.Draw(cta_mask).rounded_rectangle([(0, 0), (cta_w, cta_h)], radius=22, fill=255)

    border_img = Image.new("RGBA", (cta_w, cta_h), (0, 0, 0, 0))
    ImageDraw.Draw(border_img).rounded_rectangle([(0, 0), (cta_w, cta_h)], radius=22, outline=(96, 165, 250, 230), width=2)

    flyer.paste(cta_card, (42, cta_y), cta_mask)
    flyer.alpha_composite(border_img, (42, cta_y))

    draw.text((75, cta_y + 24), "¡Descarga CoParenting MX Hoy Mismo!", font=font_bold_cta, fill=(255, 255, 255, 255))
    draw.text((75, cta_y + 68), "Crea tu espacio familiar en 2 minutos y comienza a coordinar en armonía.", font=font_regular_body, fill=(224, 242, 254, 255))

    check_items = [
        "Plan Gratuito disponible",
        "100% Sin anuncios",
        "1 suscripción cubre ambos hogares"
    ]
    check_x = 75
    check_y = cta_y + 124
    for c_text in check_items:
        draw_check_circle(draw, check_x + 8, check_y + 8, 9, (34, 197, 94, 255))
        draw.text((check_x + 24, check_y), c_text, font=font_bold_tag, fill=(240, 253, 244, 255))
        bbox = font_bold_tag.getbbox(c_text)
        check_x += (bbox[2] - bbox[0]) + 44

    if os.path.exists(GOOGLE_PLAY_BADGE):
        gp_badge = Image.open(GOOGLE_PLAY_BADGE).convert("RGBA")
        gw, gh = gp_badge.size
        target_gw = 220
        target_gh = int(gh * (target_gw / gw))
        gp_res = gp_badge.resize((target_gw, target_gh), Image.Resampling.LANCZOS)
        badge_pos_x = W - 42 - target_gw - 30
        badge_pos_y = cta_y + (cta_h - target_gh) // 2 - 10
        flyer.paste(gp_res, (badge_pos_x, badge_pos_y), gp_res)

    draw.text((42, 1228), "Privacidad Estricta: Tus datos familiares y comprobantes viajan cifrados y nunca se comparten con terceros.", font=font_regular_footer, fill=(100, 116, 139, 255))
    draw.text((42, 1256), "CoParenting MX - Diseñado con amor para el bienestar integral de tus hijos. Disponible para Android en México.", font=font_regular_footer, fill=(71, 85, 105, 255))
    draw.text((42, 1284), "Sitio oficial: coparenting.mx - Soporte familiar: contacto@coparenting.mx", font=font_regular_footer, fill=(96, 165, 250, 255))

    out_marketing = os.path.join(OUTPUT_DIR, "coparenting_promotional_flyer.png")
    out_artifact = os.path.join(ARTIFACTS_DIR, "coparenting_promotional_flyer.png")

    flyer.convert("RGB").save(out_marketing, "PNG", quality=95)
    flyer.convert("RGB").save(out_artifact, "PNG", quality=95)
    print(f"Flyer generado con éxito en:\n- {out_marketing}\n- {out_artifact}")

if __name__ == "__main__":
    generate_flyer()
