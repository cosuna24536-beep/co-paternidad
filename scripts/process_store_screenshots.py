import os
from PIL import Image

ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"
UPLOADS_DIR = r"C:\Users\Cesar\.gemini\antigravity\brain\a3d2bce8-1701-4c0b-9d16-778e6c723333\.user_uploaded"

TARGET_W = 1080
TARGET_H = 2340

screenshots_map = [
    ("01_screenshot_custodia_home.png", os.path.join(UPLOADS_DIR, "media_1794051749962_9fadb59e.jpg")),
    ("02_screenshot_calendario.png", os.path.join(UPLOADS_DIR, "media_1794051749998_6b328ad9.jpg")),
    ("03_screenshot_gastos.png", os.path.join(UPLOADS_DIR, "media_1794051749964_1aeddd9c.jpg")),
    ("04_screenshot_chat_ia.png", os.path.join(UPLOADS_DIR, "media_1794051750006_14d5b1ae.jpg")),
    ("05_screenshot_custodia_dark.png", os.path.join(UPLOADS_DIR, "media_1794051750013_67926935.jpg")),
    ("06_screenshot_seguridad_completa.png", os.path.join(ASSETS_DIR, "06_screenshot_seguridad_completa.png"))
]

for filename, src_path in screenshots_map:
    if os.path.exists(src_path):
        im = Image.open(src_path)
        # Redimensionar manteniendo proporción o estirando suavemente al tamaño exacto de Play Store
        im_resized = im.resize((TARGET_W, TARGET_H), Image.Resampling.LANCZOS)
        out_path = os.path.join(ASSETS_DIR, filename)
        im_resized.convert("RGB").save(out_path, "PNG", quality=95)
        print(f"Procesada captura: {filename} ({TARGET_W}x{TARGET_H}) -> {out_path}")
    else:
        print(f"No existe: {src_path}")

