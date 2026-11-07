import os
from PIL import Image, ImageDraw, ImageFont, ImageFilter

OUTPUT_DIR = r"D:\03_Proyectos\co-paternidad\marketing\campaign\creatives"
ARTIFACTS_DIR = r"C:\Users\Cesar\.gemini\antigravity\brain\a3d2bce8-1701-4c0b-9d16-778e6c723333"
MOCKUP_3D = os.path.join(ARTIFACTS_DIR, ".user_uploaded", "media_1794062417580_d172bfe4.png")
ICON_PATH = r"D:\03_Proyectos\co-paternidad\docs\store_assets\01_icono_512x512.png"
GP_BADGE = r"D:\03_Proyectos\co-paternidad\marketing\landing\assets\badge-google-play.png"
SC_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"

os.makedirs(OUTPUT_DIR, exist_ok=True)

# Tipografías
def get_font(name, size, bold=False):
    fpath = r"C:\Windows\Fonts\segoeuib.ttf" if bold else r"C:\Windows\Fonts\segoeui.ttf"
    try:
        return ImageFont.truetype(fpath, size)
    except Exception:
        return ImageFont.load_default()

font_title_lg = get_font("segoe", 46, bold=True)
font_title_md = get_font("segoe", 36, bold=True)
font_title_sm = get_font("segoe", 28, bold=True)
font_card_title = get_font("segoe", 22, bold=True)
font_tag = get_font("segoe", 16, bold=True)
font_body_lg = get_font("segoe", 22, bold=False)
font_body_md = get_font("segoe", 18, bold=False)
font_body_sm = get_font("segoe", 15, bold=False)

# Helpers gráficos
def create_base_canvas(w, h, top_rgb=(12, 20, 46), bot_rgb=(5, 9, 22)):
    canvas = Image.new("RGBA", (w, h), (*top_rgb, 255))
    draw = ImageDraw.Draw(canvas)
    for y in range(h):
        r = y / h
        cr = int(top_rgb[0] * (1 - r) + bot_rgb[0] * r)
        cg = int(top_rgb[1] * (1 - r) + bot_rgb[1] * r)
        cb = int(top_rgb[2] * (1 - r) + bot_rgb[2] * r)
        draw.line([(0, y), (w, y)], fill=(cr, cg, cb, 255))
    return canvas

def add_ambient_glow(canvas, x, y, radius, color_rgba):
    glow = Image.new("RGBA", canvas.size, (0, 0, 0, 0))
    gdraw = ImageDraw.Draw(glow)
    gdraw.ellipse([x - radius, y - radius, x + radius, y + radius], fill=color_rgba)
    glow = glow.filter(ImageFilter.GaussianBlur(radius // 2))
    return Image.alpha_composite(canvas, glow)

def paste_mockup_scaled(canvas, max_w, max_h, pos_x, pos_y):
    if os.path.exists(MOCKUP_3D):
        mockup = Image.open(MOCKUP_3D).convert("RGBA")
        mw, mh = mockup.size
        ratio = min(max_w / mw, max_h / mh)
        tw, th = int(mw * ratio), int(mh * ratio)
        res = mockup.resize((tw, th), Image.Resampling.LANCZOS)
        
        # Sombra
        shadow = Image.new("RGBA", (tw, th), (0, 0, 0, 0))
        ImageDraw.Draw(shadow).ellipse([20, th - 50, tw - 20, th + 10], fill=(0, 0, 0, 160))
        shadow = shadow.filter(ImageFilter.GaussianBlur(20))
        canvas.alpha_composite(shadow, (pos_x, pos_y + 10))
        canvas.paste(res, (pos_x, pos_y), res)
        return tw, th
    return 0, 0

def draw_pill(canvas, x, y, text, font, text_color, bg_rgba, stroke_rgba):
    bbox = font.getbbox(text)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    pw, ph = tw + 28, th + 16
    pill = Image.new("RGBA", (pw, ph), (0, 0, 0, 0))
    pdraw = ImageDraw.Draw(pill)
    pdraw.rounded_rectangle([(0, 0), (pw, ph)], radius=ph // 2, fill=bg_rgba, outline=stroke_rgba, width=1)
    canvas.alpha_composite(pill, (x, y))
    ImageDraw.Draw(canvas).text((x + 14, y + 8), text, font=font, fill=text_color)
    return pw, ph

def draw_header_brand(canvas, x, y, brand_color=(255, 255, 255)):
    if os.path.exists(ICON_PATH):
        icon = Image.open(ICON_PATH).convert("RGBA").resize((56, 56), Image.Resampling.LANCZOS)
        mask = Image.new("L", (56, 56), 0)
        ImageDraw.Draw(mask).rounded_rectangle([(0, 0), (56, 56)], radius=14, fill=255)
        canvas.paste(icon, (x, y), mask)
    draw = ImageDraw.Draw(canvas)
    draw.text((x + 68, y + 4), "CoParenting MX", font=get_font("segoe", 26, bold=True), fill=brand_color)
    draw.text((x + 68, y + 34), "Crianza Compartida en Armonía", font=font_body_sm, fill=(148, 163, 184))

def draw_gp_badge(canvas, x, y, width=180):
    if os.path.exists(GP_BADGE):
        badge = Image.open(GP_BADGE).convert("RGBA")
        bw, bh = badge.size
        th = int(bh * (width / bw))
        res = badge.resize((width, th), Image.Resampling.LANCZOS)
        canvas.paste(res, (x, y), res)

def draw_check_bullet(draw, cx, cy, text, font, text_color=(240, 253, 244), max_w=None):
    r = 9
    draw.ellipse([(cx - r, cy - r), (cx + r, cy + r)], fill=(34, 197, 94))
    draw.line([(cx - 4, cy), (cx - 1, cy + 3), (cx + 4, cy - 3)], fill=(255, 255, 255), width=2)
    
    if max_w:
        words = text.split(" ")
        lines = []
        cur = ""
        for w in words:
            test = f"{cur} {w}".strip()
            bbox = font.getbbox(test)
            if (bbox[2] - bbox[0]) < max_w:
                cur = test
            else:
                lines.append(cur)
                cur = w
        if cur:
            lines.append(cur)
        
        for l_idx, line in enumerate(lines):
            draw.text((cx + 18, cy - 10 + l_idx * 24), line, font=font, fill=text_color)
        return len(lines) * 24
    else:
        draw.text((cx + 18, cy - 10), text, font=font, fill=text_color)
        return 24

# ==============================================================================
# 1. GENERACIÓN DE ANUNCIOS (1:1 y 9:16) PARA CADA ÁNGULO
# ==============================================================================

def generate_ad_financial_1x1():
    w, h = 1080, 1080
    c = create_base_canvas(w, h, top_rgb=(8, 28, 22), bot_rgb=(5, 12, 16))
    c = add_ambient_glow(c, 780, 520, 260, (16, 185, 129, 65))
    draw_header_brand(c, 60, 50)
    draw_pill(c, w - 300, 60, "CONTROL DE GASTOS", font_tag, (167, 243, 208), (6, 78, 59, 180), (16, 185, 129, 200))

    d = ImageDraw.Draw(c)
    d.text((60, 140), "Cuentas claras 50/50", font=font_title_lg, fill=(240, 253, 244))
    d.text((60, 195), "sin peleas por los tickets.", font=font_title_lg, fill=(52, 211, 153))

    desc = (
        "Registra colegiaturas, médicos y útiles escolares con foto o PDF.\n"
        "La app calcula saldos automáticos y mantiene la paz familiar."
    )
    d.text((60, 275), desc, font=font_body_lg, fill=(209, 250, 229))

    # Mockup
    paste_mockup_scaled(c, 460, 480, 570, 370)

    # Bullets de valor
    draw_check_bullet(d, 80, 410, "Cero gastos sorpresa o cobros duplicados", font_card_title)
    draw_check_bullet(d, 80, 480, "Comprobante fotográfico en cada compra", font_card_title)
    draw_check_bullet(d, 80, 550, "Reportes exportables para acuerdos formales", font_card_title)
    draw_check_bullet(d, 80, 620, "Plan Gratuito disponible · Sin anuncios", font_card_title)

    # Barra inferior CTA
    cta_bar = Image.new("RGBA", (w - 120, 150), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cta_bar)
    cd.rounded_rectangle([(0, 0), (w - 120, 150)], radius=20, fill=(6, 78, 59, 230), outline=(52, 211, 153, 220), width=2)
    c.alpha_composite(cta_bar, (60, 860))

    d = ImageDraw.Draw(c)
    d.text((95, 885), "¡Organiza tus gastos compartidos hoy!", font=font_title_sm, fill=(255, 255, 255))
    d.text((95, 930), "Disponible gratis en Google Play para México y Latinoamérica", font=font_body_md, fill=(209, 250, 229))
    draw_gp_badge(c, w - 60 - 230, 895, width=200)

    save_img(c, "ad_financiero_1x1.png")

def generate_ad_financial_9x16():
    w, h = 1080, 1920
    c = create_base_canvas(w, h, top_rgb=(8, 28, 22), bot_rgb=(5, 12, 16))
    c = add_ambient_glow(c, 540, 960, 350, (16, 185, 129, 70))
    draw_header_brand(c, 70, 80)
    draw_pill(c, w - 320, 90, "FINANZAS CLARAS", font_tag, (167, 243, 208), (6, 78, 59, 180), (16, 185, 129, 200))

    d = ImageDraw.Draw(c)
    d.text((70, 200), "¿Discusiones por el dinero", font=font_title_lg, fill=(240, 253, 244))
    d.text((70, 260), "de tus hijos?", font=font_title_lg, fill=(240, 253, 244))
    d.text((70, 320), "Cuentas 50/50 sin conflictos.", font=font_title_lg, fill=(52, 211, 153))

    desc = "Registra compras con ticket fotográfico y conoce el balance exacto en tiempo real."
    d.text((70, 410), desc, font=font_body_lg, fill=(209, 250, 229))

    # Mockup grande en el centro
    paste_mockup_scaled(c, 780, 800, 160, 520)

    # Tarjeta de puntos clave
    cbox = Image.new("RGBA", (w - 140, 260), (0, 0, 0, 0))
    cbd = ImageDraw.Draw(cbox)
    cbd.rounded_rectangle([(0, 0), (w - 140, 260)], radius=22, fill=(15, 35, 28, 230), outline=(52, 211, 153, 180), width=1)
    c.alpha_composite(cbox, (70, 1370))

    d = ImageDraw.Draw(c)
    draw_check_bullet(d, 110, 1420, "Registro inmediato con foto o archivo PDF", font_card_title)
    draw_check_bullet(d, 110, 1490, "División 50/50 o personalizada por categoría", font_card_title)
    draw_check_bullet(d, 110, 1560, "Historial transparente que previene reclamos", font_card_title)

    # CTA
    draw_gp_badge(c, (w - 260) // 2, 1680, width=260)
    d.text(((w - 380) // 2, 1790), "Descárgala gratis en Google Play", font=font_body_lg, fill=(209, 250, 229))

    save_img(c, "ad_financiero_9x16.png")

def generate_ad_custody_1x1():
    w, h = 1080, 1080
    c = create_base_canvas(w, h, top_rgb=(10, 22, 54), bot_rgb=(5, 10, 25))
    c = add_ambient_glow(c, 780, 520, 260, (37, 99, 235, 75))
    draw_header_brand(c, 60, 50)
    draw_pill(c, w - 300, 60, "CUSTODIA Y VISITAS", font_tag, (191, 219, 254), (30, 58, 138, 180), (59, 130, 246, 200))

    d = ImageDraw.Draw(c)
    d.text((60, 140), "Calendario sincronizado", font=font_title_lg, fill=(248, 250, 252))
    d.text((60, 195), "para dos hogares en paz.", font=font_title_lg, fill=(96, 165, 250))

    desc = (
        "Semanas alternas, fines de semana, vacaciones y días festivos.\n"
        "Ambos padres ven exactamente quién tiene a los niños cada día."
    )
    d.text((60, 275), desc, font=font_body_lg, fill=(203, 213, 225))

    paste_mockup_scaled(c, 460, 480, 570, 370)

    draw_check_bullet(d, 80, 410, "Turnos y festivos oficiales automáticos", font_card_title)
    draw_check_bullet(d, 80, 480, "Solicitudes de intercambio de fin de semana", font_card_title)
    draw_check_bullet(d, 80, 550, "Notificaciones de traslados y citas médicas", font_card_title)
    draw_check_bullet(d, 80, 620, "Una sola suscripción cubre a mamá y papá", font_card_title)

    cta_bar = Image.new("RGBA", (w - 120, 150), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cta_bar)
    cd.rounded_rectangle([(0, 0), (w - 120, 150)], radius=20, fill=(30, 58, 138, 230), outline=(96, 165, 250, 220), width=2)
    c.alpha_composite(cta_bar, (60, 860))

    d = ImageDraw.Draw(c)
    d.text((95, 885), "¡Coordina la custodia de tus hijos sin dudas!", font=font_title_sm, fill=(255, 255, 255))
    d.text((95, 930), "Comienza gratis hoy mismo en Google Play Store", font=font_body_md, fill=(224, 242, 254))
    draw_gp_badge(c, w - 60 - 230, 895, width=200)

    save_img(c, "ad_custodia_1x1.png")

def generate_ad_custody_9x16():
    w, h = 1080, 1920
    c = create_base_canvas(w, h, top_rgb=(10, 22, 54), bot_rgb=(5, 10, 25))
    c = add_ambient_glow(c, 540, 960, 350, (37, 99, 235, 80))
    draw_header_brand(c, 70, 80)
    draw_pill(c, w - 320, 90, "CALENDARIO 24/7", font_tag, (191, 219, 254), (30, 58, 138, 180), (59, 130, 246, 200))

    d = ImageDraw.Draw(c)
    d.text((70, 200), "¿Quién recoge a los niños hoy?", font=font_title_lg, fill=(248, 250, 252))
    d.text((70, 260), "Evita malentendidos.", font=font_title_lg, fill=(96, 165, 250))
    d.text((70, 320), "Calendario familiar sincronizado.", font=font_title_md, fill=(224, 242, 254))

    desc = "Consulta turnos, vacaciones escolares y citas médicas en tiempo real desde tu celular."
    d.text((70, 395), desc, font=font_body_lg, fill=(203, 213, 225))

    paste_mockup_scaled(c, 780, 800, 160, 510)

    cbox = Image.new("RGBA", (w - 140, 260), (0, 0, 0, 0))
    cbd = ImageDraw.Draw(cbox)
    cbd.rounded_rectangle([(0, 0), (w - 140, 260)], radius=22, fill=(18, 32, 68, 230), outline=(96, 165, 250, 180), width=1)
    c.alpha_composite(cbox, (70, 1370))

    d = ImageDraw.Draw(c)
    draw_check_bullet(d, 110, 1420, "Algoritmo de días festivos oficiales y vacaciones", font_card_title)
    draw_check_bullet(d, 110, 1490, "Solicitudes formales para cambio de día o fin de semana", font_card_title)
    draw_check_bullet(d, 110, 1560, "Check-in de entrega para seguridad y tranquilidad", font_card_title)

    draw_gp_badge(c, (w - 260) // 2, 1680, width=260)
    d.text(((w - 360) // 2, 1790), "Descarga CoParenting MX Gratis", font=font_body_lg, fill=(224, 242, 254))

    save_img(c, "ad_custodia_9x16.png")

def generate_ad_ai_1x1():
    w, h = 1080, 1080
    c = create_base_canvas(w, h, top_rgb=(28, 12, 45), bot_rgb=(10, 5, 20))
    c = add_ambient_glow(c, 780, 520, 260, (168, 85, 247, 75))
    draw_header_brand(c, 60, 50)
    draw_pill(c, w - 300, 60, "ASISTENTE IA NEUTRAL", font_tag, (243, 232, 255), (88, 28, 135, 180), (168, 85, 247, 200))

    d = ImageDraw.Draw(c)
    d.text((60, 140), "Mensajes pacíficos y neutrales", font=font_title_lg, fill=(250, 245, 255))
    d.text((60, 195), "gracias a la Inteligencia Artificial.", font=font_title_lg, fill=(192, 132, 252))

    desc = (
        "La IA aplica el método BIFF (Breve, Informativo, Firme y Amable)\n"
        "para neutralizar la tensión y proteger la armonía de tus hijos."
    )
    d.text((60, 275), desc, font=font_body_lg, fill=(233, 213, 255))

    paste_mockup_scaled(c, 460, 480, 570, 370)

    draw_check_bullet(d, 80, 410, "Filtro de hostilidad y dobles sentidos", font_card_title)
    draw_check_bullet(d, 80, 480, "Sugerencias de redacción constructiva", font_card_title)
    draw_check_bullet(d, 80, 550, "Respuestas rápidas para cambios de planes", font_card_title)
    draw_check_bullet(d, 80, 620, "Privacidad total: tus mensajes no se comparten", font_card_title)

    cta_bar = Image.new("RGBA", (w - 120, 150), (0, 0, 0, 0))
    cd = ImageDraw.Draw(cta_bar)
    cd.rounded_rectangle([(0, 0), (w - 120, 150)], radius=20, fill=(88, 28, 135, 230), outline=(192, 132, 252, 220), width=2)
    c.alpha_composite(cta_bar, (60, 860))

    d = ImageDraw.Draw(c)
    d.text((95, 885), "¡Recupera la paz en tu comunicación familiar!", font=font_title_sm, fill=(255, 255, 255))
    d.text((95, 930), "Pruébalo gratis hoy en Android · CoParenting MX", font=font_body_md, fill=(243, 232, 255))
    draw_gp_badge(c, w - 60 - 230, 895, width=200)

    save_img(c, "ad_paz_ia_1x1.png")

def generate_ad_ai_9x16():
    w, h = 1080, 1920
    c = create_base_canvas(w, h, top_rgb=(28, 12, 45), bot_rgb=(10, 5, 20))
    c = add_ambient_glow(c, 540, 960, 350, (168, 85, 247, 80))
    draw_header_brand(c, 70, 80)
    draw_pill(c, w - 320, 90, "MÉTODO BIFF CON IA", font_tag, (243, 232, 255), (88, 28, 135, 180), (168, 85, 247, 200))

    d = ImageDraw.Draw(c)
    d.text((70, 200), "¿Mensajes tensos con tu ex?", font=font_title_lg, fill=(250, 245, 255))
    d.text((70, 260), "Comunícate sin fricción.", font=font_title_lg, fill=(192, 132, 252))
    d.text((70, 320), "Asistente de IA para crianza en armonía.", font=font_title_md, fill=(243, 232, 255))

    desc = "Escribe lo que sientes y el asistente te ayudará a redactarlo de forma neutral, clara y respetuosa."
    d.text((70, 395), desc, font=font_body_lg, fill=(233, 213, 255))

    paste_mockup_scaled(c, 780, 800, 160, 510)

    cbox = Image.new("RGBA", (w - 140, 260), (0, 0, 0, 0))
    cbd = ImageDraw.Draw(cbox)
    cbd.rounded_rectangle([(0, 0), (w - 140, 260)], radius=22, fill=(35, 18, 54, 230), outline=(192, 132, 252, 180), width=1)
    c.alpha_composite(cbox, (70, 1370))

    d = ImageDraw.Draw(c)
    draw_check_bullet(d, 110, 1420, "Reescribe peticiones difíciles con tono constructivo", font_card_title)
    draw_check_bullet(d, 110, 1490, "Mantiene el foco 100% en el bienestar de los niños", font_card_title)
    draw_check_bullet(d, 110, 1560, "Historial privado e inalterable ante cualquier duda", font_card_title)

    draw_gp_badge(c, (w - 260) // 2, 1680, width=260)
    d.text(((w - 380) // 2, 1790), "Descarga CoParenting MX Gratis", font=font_body_lg, fill=(243, 232, 255))

    save_img(c, "ad_paz_ia_9x16.png")

# ==============================================================================
# 2. CARRUSEL EDUCATIVO DE 5 DIAPOSITIVAS (1080 x 1350)
# ==============================================================================

def generate_carousel():
    w, h = 1080, 1350

    slides = [
        {
            "num": "1/5",
            "tag": "GUÍA DE CRIANZA COMPARTIDA",
            "title_1": "¿Cómo coordinar dos hogares",
            "title_2": "sin terminar en conflicto?",
            "sub": "5 herramientas indispensables que toda familia moderna necesita para vivir en paz.",
            "content_type": "cover",
            "color": (59, 130, 246)
        },
        {
            "num": "2/5",
            "tag": "HERRAMIENTA 1: CALENDARIO INTELIGENTE",
            "title_1": "Turnos claros y acordados.",
            "title_2": "Cero sorpresas en vacaciones.",
            "sub": "Sincroniza semanas alternas, festivos de ley y periodos vacacionales. Solicita intercambios con un clic.",
            "bullets": [
                "Visualización automática de turnos (Lunes a Domingo)",
                "Prioridad programada para festivos y fechas especiales",
                "Registro formal de cambios aceptados por ambos padres"
            ],
            "color": (37, 99, 235)
        },
        {
            "num": "3/5",
            "tag": "HERRAMIENTA 2: GASTOS Y SALDOS 50/50",
            "title_1": "Transparencia económica total.",
            "title_2": "Cuentas claras, amistades largas.",
            "sub": "Registra cada compra médica, escolar o recreativa con comprobante adjunto. El sistema calcula quién debe a quién.",
            "bullets": [
                "Adjunta fotografías de tickets o facturas PDF",
                "División automática 50/50 o en porcentajes pactados",
                "Botón para saldar deudas y registrar pagos al instante"
            ],
            "color": (16, 185, 129)
        },
        {
            "num": "4/5",
            "tag": "HERRAMIENTA 3: MEDIADOR CON IA",
            "title_1": "Comunicación neutra y sana.",
            "title_2": "El Método BIFF a tu servicio.",
            "sub": "¿Sientes frustración al escribir? La IA reformula tus mensajes para que sean Breves, Informativos, Firmes y Amables.",
            "bullets": [
                "Elimina adjetivos y reproches del pasado",
                "Enfoca cada mensaje en las necesidades del menor",
                "Previene escaladas de tensión en conversaciones sensibles"
            ],
            "color": (168, 85, 247)
        },
        {
            "num": "5/5",
            "tag": "EMPIEZA HOY MISMO",
            "title_1": "Tus hijos merecen crecer",
            "title_2": "en un entorno armonioso.",
            "sub": "CoParenting MX ya está disponible en Google Play Store con un Plan Gratuito para siempre.",
            "bullets": [
                "Una sola suscripción cubre ambos hogares",
                "100% Sin anuncios ni recolección de datos privados",
                "Respaldo criptográfico SHA-256 para tus acuerdos"
            ],
            "content_type": "cta",
            "color": (14, 165, 233)
        }
    ]

    for idx, s in enumerate(slides):
        c = create_base_canvas(w, h, top_rgb=(10, 16, 38), bot_rgb=(5, 9, 21))
        c = add_ambient_glow(c, w // 2, 600, 300, (*s["color"], 70))
        draw_header_brand(c, 60, 50)
        draw_pill(c, w - 180, 56, s["num"], font_tag, (255, 255, 255), (30, 58, 138, 200), (*s["color"], 230))

        d = ImageDraw.Draw(c)
        draw_pill(c, 60, 140, s["tag"], font_tag, (56, 189, 248), (15, 23, 42, 200), (56, 189, 248, 160))

        d.text((60, 190), s["title_1"], font=font_title_lg, fill=(248, 250, 252))
        d.text((60, 245), s["title_2"], font=font_title_lg, fill=(96, 165, 250))
        
        # Word wrapping para s["sub"] para evitar desborde
        sub_words = s["sub"].split(" ")
        sub_lines = []
        cur_sub = ""
        for sw in sub_words:
            test_sub = f"{cur_sub} {sw}".strip()
            bbox = font_body_lg.getbbox(test_sub)
            if (bbox[2] - bbox[0]) < (w - 120):
                cur_sub = test_sub
            else:
                sub_lines.append(cur_sub)
                cur_sub = sw
        if cur_sub:
            sub_lines.append(cur_sub)
        for sl_idx, sline in enumerate(sub_lines):
            d.text((60, 315 + sl_idx * 30), sline, font=font_body_lg, fill=(203, 213, 225))

        if s.get("content_type") == "cover":
            # Portada: Mockup centrado grande + swipe
            paste_mockup_scaled(c, 520, 540, (w - 520) // 2 + 10, 420)
            swipe_box = Image.new("RGBA", (340, 60), (0, 0, 0, 0))
            ImageDraw.Draw(swipe_box).rounded_rectangle([(0, 0), (340, 60)], radius=30, fill=(30, 58, 138, 200), outline=(59, 130, 246, 220), width=1)
            c.alpha_composite(swipe_box, ((w - 340) // 2, 1160))
            ImageDraw.Draw(c).text(((w - 290) // 2, 1176), "Desliza para leer la guía  ››", font=font_card_title, fill=(255, 255, 255))

        elif s.get("content_type") == "cta":
            # Cierre: Mockup mediano + bullets + Gran botón de descarga
            paste_mockup_scaled(c, 420, 440, (w - 420) // 2 + 10, 390)
            
            # Bullets
            by = 860
            for b_text in s.get("bullets", []):
                draw_check_bullet(d, 90, by + 12, b_text, font_card_title)
                by += 60

            # CTA Card
            cta_bar = Image.new("RGBA", (w - 120, 160), (0, 0, 0, 0))
            cd = ImageDraw.Draw(cta_bar)
            cd.rounded_rectangle([(0, 0), (w - 120, 160)], radius=22, fill=(30, 58, 138, 240), outline=(96, 165, 250, 230), width=2)
            c.alpha_composite(cta_bar, (60, 1080))
            
            d = ImageDraw.Draw(c)
            d.text((95, 1110), "¡Descarga CoParenting MX Hoy Mismo!", font=font_title_sm, fill=(255, 255, 255))
            d.text((95, 1155), "Disponible en Google Play Store para México y Latinoamérica", font=font_body_md, fill=(224, 242, 254))
            draw_gp_badge(c, w - 60 - 240, 1120, width=210)

            d.text((60, 1280), "CoParenting MX · Crianza compartida en armonía · coparenting.mx", font=font_body_sm, fill=(100, 116, 139))

        else:
            # Diapositivas 2, 3 y 4: Mockup a la derecha, tarjeta de bullets a la izquierda
            paste_mockup_scaled(c, 460, 480, 560, 420)

            cbox = Image.new("RGBA", (460, 410), (0, 0, 0, 0))
            cbd = ImageDraw.Draw(cbox)
            cbd.rounded_rectangle([(0, 0), (460, 410)], radius=20, fill=(18, 28, 54, 220), outline=(42, 60, 96, 200), width=1)
            c.alpha_composite(cbox, (60, 430))

            d = ImageDraw.Draw(c)
            by = 460
            for b_text in s.get("bullets", []):
                h_used = draw_check_bullet(d, 90, by + 12, b_text, font_body_lg, max_w=360)
                by += max(h_used + 40, 85)

            # Banner recordatorio inferior
            draw_pill(c, 60, 960, "CONSEJO COPARENTING", font_tag, (250, 204, 21), (66, 32, 6, 200), (234, 179, 8, 220))
            d = ImageDraw.Draw(c)
            d.text((60, 1010), "Un acuerdo por escrito y visible en la app ahorra meses de discusiones familiares.", font=font_card_title, fill=(248, 250, 252))

            # Indicador de swipe
            d.text((w - 220, 1260), "Siguiente  ››", font=font_card_title, fill=(148, 163, 184))

        save_img(c, f"carrusel_slide_{idx+1}.png")

def save_img(canvas, filename):
    out_path = os.path.join(OUTPUT_DIR, filename)
    artifact_path = os.path.join(ARTIFACTS_DIR, filename)
    canvas.convert("RGB").save(out_path, "PNG", quality=95)
    canvas.convert("RGB").save(artifact_path, "PNG", quality=95)
    print(f"Generado: {filename}")

if __name__ == "__main__":
    print("Iniciando generación de Kit de Anuncios y Carrusel...")
    generate_ad_financial_1x1()
    generate_ad_financial_9x16()
    generate_ad_custody_1x1()
    generate_ad_custody_9x16()
    generate_ad_ai_1x1()
    generate_ad_ai_9x16()
    generate_carousel()
    print("¡Todos los creativos fueron generados exitosamente!")
