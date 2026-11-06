from PIL import Image, ImageDraw, ImageFont
import os
import sys

sys.stdout.reconfigure(encoding='utf-8')

ASSETS_DIR = r"D:\03_Proyectos\co-paternidad\docs\store_assets"

print("Iniciando limpieza profesional de capturas de pantalla...")

font_title = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 54)
font_banner = ImageFont.truetype(r"C:\Windows\Fonts\segoeuib.ttf", 28)

# -------------------------------------------------------------
# 1. 01_screenshot_custodia_home.png
# -------------------------------------------------------------
p1 = os.path.join(ASSETS_DIR, "01_screenshot_custodia_home.png")
im1 = Image.open(p1).copy()
d1 = ImageDraw.Draw(im1)

# Status bar superior
d1.rectangle([(0, 0), (1080, 145)], fill=(10, 13, 21, 255))
# Navigation bar inferior
d1.rectangle([(0, 2210), (1080, 2340)], fill=(14, 22, 38, 255))

# Saludo: borrar 'Hola, Reviewer' y escribir 'Hola, Carlos'
d1.rectangle([(60, 435), (680, 505)], fill=(10, 13, 21, 255))
d1.text((65, 438), "Hola, Carlos", fill=(255, 255, 255, 255), font=font_title)

# Banner de custodia: borrar 'Turno de Reviewer Test' y poner 'Turno de Carlos'
# Coordenadas absolutas: x=175..720, y=1374..1415
d1.rectangle([(175, 1374), (720, 1415)], fill=(54, 81, 142, 255))
d1.text((178, 1378), "Turno de Carlos", fill=(160, 195, 255, 255), font=font_banner)

im1.save(p1)
print("• 01_screenshot_custodia_home.png procesada (Status/Nav bar eliminadas, 'Hola, Carlos' y 'Turno de Carlos').")

# -------------------------------------------------------------
# 2. 03_screenshot_calendario.png
# -------------------------------------------------------------
p2 = os.path.join(ASSETS_DIR, "03_screenshot_calendario.png")
im2 = Image.open(p2).copy()
d2 = ImageDraw.Draw(im2)
d2.rectangle([(0, 0), (1080, 145)], fill=(18, 24, 38, 255))
d2.rectangle([(0, 2210), (1080, 2340)], fill=(18, 24, 38, 255))
im2.save(p2)
print("• 03_screenshot_calendario.png procesada (Status bar y Nav bar eliminadas).")

# -------------------------------------------------------------
# 3. 05_screenshot_gastos.png
# -------------------------------------------------------------
p3 = os.path.join(ASSETS_DIR, "05_screenshot_gastos.png")
im3 = Image.open(p3).copy()
d3 = ImageDraw.Draw(im3)
d3.rectangle([(0, 0), (1080, 145)], fill=(117, 117, 117, 255))
d3.rectangle([(0, 2210), (1080, 2340)], fill=(117, 117, 117, 255))
im3.save(p3)
print("• 05_screenshot_gastos.png procesada (Status bar y Nav bar eliminadas).")

# -------------------------------------------------------------
# 4. 04_screenshot_chat_ia.png
# -------------------------------------------------------------
p4 = os.path.join(ASSETS_DIR, "04_screenshot_chat_ia.png")
im4 = Image.open(p4).copy()
d4 = ImageDraw.Draw(im4)
d4.rectangle([(0, 0), (1080, 145)], fill=(18, 24, 38, 255))
d4.rectangle([(0, 2210), (1080, 2340)], fill=(14, 22, 38, 255))
im4.save(p4)
print("• 04_screenshot_chat_ia.png procesada (Status bar y Nav bar eliminadas).")

# -------------------------------------------------------------
# 5. 06_screenshot_actividades.png (Modo Claro)
# -------------------------------------------------------------
p5 = os.path.join(ASSETS_DIR, "06_screenshot_actividades.png")
im5 = Image.open(p5).copy()
d5 = ImageDraw.Draw(im5)
d5.rectangle([(0, 0), (1080, 145)], fill=(245, 247, 251, 255))
d5.rectangle([(0, 2210), (1080, 2340)], fill=(255, 255, 255, 255))
im5.save(p5)
print("• 06_screenshot_actividades.png procesada (Status bar y Nav bar eliminadas).")

# -------------------------------------------------------------
# 6. 06_screenshot_seguridad_completa.png
# -------------------------------------------------------------
p6 = os.path.join(ASSETS_DIR, "06_screenshot_seguridad_completa.png")
im6 = Image.open(p6).copy()
d6 = ImageDraw.Draw(im6)
d6.rectangle([(0, 0), (1080, 145)], fill=(18, 24, 38, 255))
d6.rectangle([(0, 2210), (1080, 2340)], fill=(18, 24, 38, 255))
im6.save(p6)
print("• 06_screenshot_seguridad_completa.png procesada (Status bar y Nav bar eliminadas).")

print("¡Todas las 6 capturas han sido limpiadas y pulidas profesionalmente!")

