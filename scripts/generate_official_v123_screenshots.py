import os
import sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter

sys.stdout.reconfigure(encoding='utf-8')

OUTPUT_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets\v1.2.3_oficiales\android_phone_1080x1920"
os.makedirs(OUTPUT_DIR, exist_ok=True)

W, H = 1080, 1920

slides_config = [
    {
        "file": "01-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\home.png",
        "label": "ORGANIZACIÓN FAMILIAR",
        "line1": "Co-paternidad en paz",
        "line2": "y acuerdos claros"
    },
    {
        "file": "02-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\calendar.png",
        "label": "CUSTODIA Y CALENDARIO",
        "line1": "Semanas alternas",
        "line2": "y festivos en orden"
    },
    {
        "file": "03-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\expenses.png",
        "label": "FINANZAS TRANSPARENTES",
        "line1": "Cuentas claras 50/50",
        "line2": "con comprobante"
    },
    {
        "file": "04-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\assistant.png",
        "label": "COMUNICACIÓN ASERTIVA",
        "line1": "Asistente neutral con IA",
        "line2": "mensajes sin fricción"
    },
    {
        "file": "05-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\health-growth.png",
        "label": "SALUD Y CRECIMIENTO",
        "line1": "Expediente médico",
        "line2": "y curvas de la OMS"
    },
    {
        "file": "06-device-bottom.png",
        "capture": r"D:\03_Proyectos\co-paternidad\marketing\reels-remotion\public\screens-v2\home-tools.png",
        "label": "ESPACIO FAMILIAR",
        "line1": "Salud, escuela y legal",
        "line2": "en un solo lugar",
        "y_offset": 260
    }
]

def render_slide(cfg):
    # 1. Canvas base
    img = Image.new("RGBA", (W, H), (248, 250, 252, 255))
    
    # 2. Aurora suave superior
    aurora = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    aurora_draw = ImageDraw.Draw(aurora)
    aurora_draw.ellipse([(-120, -120), (620, 520)], fill=(59, 130, 246, 32))
    aurora_draw.ellipse([(460, -60), (1160, 460)], fill=(139, 92, 246, 24))
    aurora = aurora.filter(ImageFilter.GaussianBlur(85))
    img = Image.alpha_composite(img, aurora)
    
    draw = ImageDraw.Draw(img)
    
    # 3. Tipografía de alta precisión
    font_label = ImageFont.truetype(r"C:\Windows\Fonts\seguisb.ttf", 25)
    font_headline = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 58)
    
    # Label con char-spacing elegante
    label_text = cfg["label"]
    char_spacing = 3
    total_label_w = sum(font_label.getlength(c) for c in label_text) + (len(label_text) - 1) * char_spacing
    cur_x = (W - total_label_w) / 2
    for c in label_text:
        draw.text((cur_x, 110), c, font=font_label, fill=(37, 99, 235, 255))
        cur_x += font_label.getlength(c) + char_spacing
        
    # Titular principal (2 líneas)
    l1 = cfg["line1"]
    l2 = cfg["line2"]
    w1 = font_headline.getlength(l1)
    w2 = font_headline.getlength(l2)
    draw.text(((W - w1) / 2, 168), l1, font=font_headline, fill=(15, 23, 42, 255))
    draw.text(((W - w2) / 2, 242), l2, font=font_headline, fill=(15, 23, 42, 255))
    
    # 4. Parámetros del Mockup de Teléfono (empieza en y = 440, respiro de 140px con el texto)
    phone_top = 440
    phone_w = 840
    phone_left = (W - phone_w) // 2 # 120
    phone_right = phone_left + phone_w # 960
    phone_bottom = H + 120 # Sangrado inferior natural
    phone_radius = 54
    
    # Sombra multicapa suave
    shadow_mask = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    s_draw = ImageDraw.Draw(shadow_mask)
    s_draw.rounded_rectangle(
        [(phone_left - 12, phone_top + 12), (phone_right + 12, phone_bottom)],
        radius=phone_radius + 6,
        fill=(15, 23, 42, 65)
    )
    shadow_mask = shadow_mask.filter(ImageFilter.GaussianBlur(34))
    img = Image.alpha_composite(img, shadow_mask)
    
    # Chasis exterior
    phone_img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    p_draw = ImageDraw.Draw(phone_img)
    p_draw.rounded_rectangle(
        [(phone_left, phone_top), (phone_right, phone_bottom)],
        radius=phone_radius,
        fill=(24, 27, 34, 255),
        outline=(55, 65, 81, 255),
        width=2
    )
    
    # Pantalla interior
    bezel = 16
    screen_left = phone_left + bezel
    screen_top = phone_top + bezel
    screen_right = phone_right - bezel
    screen_bottom = phone_bottom
    screen_w = screen_right - screen_left
    screen_h = screen_bottom - screen_top
    screen_radius = phone_radius - bezel // 2
    
    # Cargar captura real
    cap_path = cfg["capture"]
    if not os.path.exists(cap_path):
        raise FileNotFoundError(f"Captura no encontrada: {cap_path}")
        
    app_cap = Image.open(cap_path).convert("RGBA")
    cw, ch = app_cap.size
    
    y_offset = cfg.get("y_offset", 0)
    if y_offset > 0:
        app_cap = app_cap.crop((0, y_offset, cw, ch))
        cw, ch = app_cap.size
        
    target_ch = int(ch * (screen_w / cw))
    app_cap_resized = app_cap.resize((screen_w, target_ch), Image.Resampling.LANCZOS)
    
    # Canvas para la pantalla
    screen_crop = Image.new("RGBA", (screen_w, screen_h), (18, 19, 22, 255))
    screen_crop.paste(app_cap_resized, (0, 0))
    
    # Limpiar barra de estado superior nativa (primeros 75px)
    sc_draw = ImageDraw.Draw(screen_crop)
    sc_draw.rectangle([(0, 0), (screen_w, 75)], fill=(18, 19, 22, 255))
    
    # Dibujar barra de estado estética oficial (9:41 + iconos)
    font_status = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 18)
    sc_draw.text((34, 24), "9:41", font=font_status, fill=(240, 240, 240, 230))
    
    # Iconos: señal celular (4 barritas)
    for bi in range(4):
        bx = screen_w - 95 + bi * 6
        bh = 6 + bi * 3
        sc_draw.rectangle([(bx, 38 - bh), (bx + 3, 38)], fill=(240, 240, 240, 210))
    # Icono Wi-Fi (3 arcos aproximados o indicador)
    sc_draw.arc([(screen_w - 65, 23), (screen_w - 47, 41)], start=210, end=330, fill=(240, 240, 240, 210), width=2)
    sc_draw.arc([(screen_w - 61, 27), (screen_w - 51, 37)], start=210, end=330, fill=(240, 240, 240, 210), width=2)
    sc_draw.ellipse([(screen_w - 57, 34), (screen_w - 55, 36)], fill=(240, 240, 240, 210))
    # Icono Batería
    sc_draw.rounded_rectangle([(screen_w - 38, 25), (screen_w - 14, 38)], radius=3, outline=(240, 240, 240, 200), width=1)
    sc_draw.rectangle([(screen_w - 36, 27), (screen_w - 20, 36)], fill=(240, 240, 240, 200))
    sc_draw.rectangle([(screen_w - 13, 29), (screen_w - 11, 34)], fill=(240, 240, 240, 200))
    
    # Máscara redondeada para la pantalla
    screen_mask = Image.new("L", (screen_w, screen_h), 0)
    sm_draw = ImageDraw.Draw(screen_mask)
    sm_draw.rounded_rectangle([(0, 0), (screen_w, screen_h + 100)], radius=screen_radius, fill=255)
    
    # Pegar pantalla
    phone_img.paste(screen_crop, (screen_left, screen_top), screen_mask)
    
    # Punch hole cámara frontal
    punch_x = W // 2
    punch_y = screen_top + 26
    punch_r = 10
    p_draw.ellipse(
        [(punch_x - punch_r, punch_y - punch_r), (punch_x + punch_r, punch_y + punch_r)],
        fill=(10, 10, 12, 255),
        outline=(38, 42, 50, 255),
        width=1
    )
    p_draw.ellipse(
        [(punch_x - 3, punch_y - 3), (punch_x + 3, punch_y + 3)],
        fill=(22, 28, 44, 255)
    )
    
    final_img = Image.alpha_composite(img, phone_img)
    out_file = os.path.join(OUTPUT_DIR, cfg["file"])
    final_img.convert("RGB").save(out_file, "PNG", quality=95)
    print(f"✓ Generada: {cfg['file']} -> {out_file}")

if __name__ == "__main__":
    print("Iniciando generación oficial de las 6 láminas de Play Store...")
    for c in slides_config:
        render_slide(c)
    print("¡Todas las láminas generadas exitosamente en 1080x1920!")
