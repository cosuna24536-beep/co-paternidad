import os
import math
from PIL import Image, ImageDraw, ImageFont, ImageFilter

def create_feature_graphic():
    width = 1024
    height = 500

    # 1. Create base RGB image with sleek dark gradient
    # Background: #0B111E to #050811
    base = Image.new("RGB", (width, height), (11, 17, 30))
    draw = ImageDraw.Draw(base)

    for y in range(height):
        ratio = y / height
        r = int(11 * (1 - ratio) + 5 * ratio)
        g = int(17 * (1 - ratio) + 8 * ratio)
        b = int(30 * (1 - ratio) + 17 * ratio)
        draw.line([(0, y), (width, y)], fill=(r, g, b))

    # 2. Add subtle radiant ambient glows (Blue & Teal)
    glow_layer = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    glow_draw = ImageDraw.Draw(glow_layer)

    # Primary blue glow top-left / center-left
    glow_draw.ellipse([-100, -100, 600, 450], fill=(0, 88, 190, 80))
    # Emerald / teal glow bottom-right
    glow_draw.ellipse([600, 150, 1150, 600], fill=(16, 185, 129, 60))
    # Soft purple/indigo center accent
    glow_draw.ellipse([300, 80, 800, 480], fill=(79, 70, 229, 35))

    glow_layer = glow_layer.filter(ImageFilter.GaussianBlur(80))
    base.paste(glow_layer, (0, 0), glow_layer)

    # 3. Add App Icon on the left side
    icon_path = 'd:/03_Proyectos/co-paternidad/apps/mobile-flutter/assets/images/logo.png'
    if os.path.exists(icon_path):
        icon = Image.open(icon_path).convert("RGBA")
        icon_size = 230
        icon = icon.resize((icon_size, icon_size), Image.Resampling.LANCZOS)

        # Rounded corners mask for icon
        mask = Image.new('L', (icon_size, icon_size), 0)
        mask_draw = ImageDraw.Draw(mask)
        mask_draw.rounded_rectangle([(0, 0), (icon_size, icon_size)], radius=50, fill=255)

        # Icon drop shadow
        shadow_padding = 40
        shadow_layer = Image.new('RGBA', (icon_size + shadow_padding * 2, icon_size + shadow_padding * 2), (0, 0, 0, 0))
        shadow_draw = ImageDraw.Draw(shadow_layer)
        shadow_draw.rounded_rectangle(
            [(shadow_padding, shadow_padding + 10), (shadow_padding + icon_size, shadow_padding + icon_size + 10)],
            radius=50,
            fill=(0, 0, 0, 140)
        )
        shadow_layer = shadow_layer.filter(ImageFilter.GaussianBlur(25))

        icon_x = 90
        icon_y = (height - icon_size) // 2

        base.paste(shadow_layer, (icon_x - shadow_padding, icon_y - shadow_padding), shadow_layer)
        base.paste(icon, (icon_x, icon_y), mask)

        # Elegant border stroke around icon
        stroke_layer = Image.new('RGBA', (icon_size, icon_size), (0, 0, 0, 0))
        stroke_draw = ImageDraw.Draw(stroke_layer)
        stroke_draw.rounded_rectangle([(0, 0), (icon_size, icon_size)], radius=50, outline=(255, 255, 255, 45), width=3)
        base.paste(stroke_layer, (icon_x, icon_y), stroke_layer)

    # 4. Text elements
    font_bold_title = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 56)
    font_sub = ImageFont.truetype("C:/Windows/Fonts/segoeui.ttf", 22)
    font_pill = ImageFont.truetype("C:/Windows/Fonts/segoeuib.ttf", 15)

    text_x = 360
    title_y = 135

    final_draw = ImageDraw.Draw(base)

    # Title: Co-Paternidad
    final_draw.text((text_x, title_y), "Co-Paternidad", font=font_bold_title, fill=(255, 255, 255))

    # Subtitle: Organización Familiar y Crianza Compartida
    sub_y = title_y + 78
    final_draw.text((text_x, sub_y), "Organización Familiar y Crianza Compartida", font=font_sub, fill=(203, 213, 225))

    # Second line: Claridad en acuerdos, calendario y finanzas
    sub_y2 = sub_y + 36
    final_draw.text((text_x, sub_y2), "Claridad en acuerdos, calendario, gastos y bienestar de tus hijos", font=font_sub, fill=(148, 163, 184))

    # 5. Feature Badges / Pills
    pills = ["Calendario", "Gastos Compartidos", "Centro de Acuerdos", "Diario"]
    pill_x = text_x
    pill_y = sub_y2 + 58

    for pill in pills:
        bbox = font_pill.getbbox(pill)
        pill_w = (bbox[2] - bbox[0]) + 30
        pill_h = 36

        # Pill background (glassmorphic dark pill)
        pill_box = [(pill_x, pill_y), (pill_x + pill_w, pill_y + pill_h)]
        final_draw.rounded_rectangle(pill_box, radius=18, fill=(30, 41, 59), outline=(51, 65, 85), width=1)
        # Dot indicator
        final_draw.ellipse([(pill_x + 12, pill_y + 14), (pill_x + 20, pill_y + 22)], fill=(16, 185, 129))
        # Text
        final_draw.text((pill_x + 26, pill_y + 9), pill, font=font_pill, fill=(241, 245, 249))

        pill_x += pill_w + 12

    # Save to assets and artifact directory
    out_path = 'd:/03_Proyectos/co-paternidad/apps/mobile-flutter/assets/images/feature_graphic_1024x500.png'
    base.save(out_path, format="PNG", optimize=True)
    print("Feature graphic generated successfully at:", out_path)

    artifact_path = 'C:/Users/Cesar/.gemini/antigravity-ide/brain/a3d2bce8-1701-4c0b-9d16-778e6c723333/feature_graphic_1024x500.png'
    base.save(artifact_path, format="PNG", optimize=True)
    print("Artifact saved at:", artifact_path)

if __name__ == "__main__":
    create_feature_graphic()
