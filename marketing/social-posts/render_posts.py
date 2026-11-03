"""Genera tarjetas estáticas de promoción sin datos ni capturas de usuarios."""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE / "output"
LOGO = HERE.parent / "landing" / "assets" / "brand-mark.png"
W, H = 1080, 1350
INK = "#1c2b40"
BLUE = "#2f6be5"
CORAL = "#e9877f"
PAPER = "#f7f4ed"
MUTED = "#667181"
WHITE = "#ffffff"
REG = Path("C:/Windows/Fonts/segoeui.ttf")
BOLD = Path("C:/Windows/Fonts/segoeuib.ttf")
SERIF = Path("C:/Windows/Fonts/georgia.ttf")


def f(path, size):
    return ImageFont.truetype(str(path), size)


def wrapped(draw, text, x, y, font, fill, max_width, leading=1.17):
    for para in text.split("\n"):
        line = ""
        for word in para.split():
            candidate = f"{line} {word}".strip()
            if draw.textbbox((0, 0), candidate, font=font)[2] <= max_width:
                line = candidate
            else:
                if line:
                    draw.text((x, y), line, font=font, fill=fill)
                    y += round(font.size * leading)
                line = word
        if line:
            draw.text((x, y), line, font=font, fill=fill)
            y += round(font.size * leading)
    return y


def base(filename, number, title, subtitle):
    im = Image.new("RGB", (W, H), PAPER)
    d = ImageDraw.Draw(im)
    brand = Image.open(LOGO).convert("RGBA").resize((70, 70), Image.Resampling.LANCZOS)
    im.paste(brand, (70, 55), brand)
    d.text((160, 75), "CoParenting MX", font=f(BOLD, 27), fill=INK)
    d.text((872, 82), f"{number:02d} / 03", font=f(BOLD, 18), fill=MUTED)
    d.line((70, 150, 1010, 150), fill="#d8d9dc", width=2)
    d.ellipse((840, 185, 1080, 425), fill="#f0cabb")
    d.ellipse((-130, 905, 170, 1205), fill="#dce6fa")
    y = wrapped(d, title, 72, 218, f(SERIF, 59), INK, 875, 1.12)
    d.text((75, y + 12), subtitle, font=f(REG, 22), fill=MUTED)
    d.text((74, 1265), "Conoce la app en Google Play", font=f(BOLD, 19), fill=BLUE)
    im.save(OUT / filename)
    return im, d


def agenda():
    im, d = base("01-fechas-compartidas.png", 1, "Las fechas\ncompartidas, a la vista.", "Agenda familiar para coordinar entre dos hogares.")
    d.rounded_rectangle((115, 520, 965, 1110), radius=34, fill=WHITE, outline="#e2e5e9", width=2)
    d.text((165, 565), "SEMANA FAMILIAR", font=f(BOLD, 21), fill=MUTED)
    d.text((165, 615), "Octubre", font=f(SERIF, 46), fill=INK)
    d.text((385, 634), "2026", font=f(REG, 22), fill=MUTED)
    days, dates = ["LUN", "MAR", "MIÉ", "JUE", "VIE"], ["19", "20", "21", "22", "23"]
    for i, (day, date) in enumerate(zip(days, dates)):
        x = 185 + i * 150
        d.text((x, 720), day, font=f(BOLD, 17), fill=MUTED)
        if i == 2:
            d.ellipse((x - 13, 758, x + 55, 826), fill=BLUE)
            d.text((x + 6, 775), date, font=f(BOLD, 23), fill=WHITE)
        else:
            d.text((x + 5, 775), date, font=f(REG, 24), fill=INK)
    d.line((160, 875, 920, 875), fill="#e8ebef", width=2)
    d.rounded_rectangle((160, 912, 920, 1035), radius=20, fill="#eef3ff")
    d.rounded_rectangle((184, 936, 196, 1010), radius=6, fill=BLUE)
    d.text((225, 930), "Actividad escolar", font=f(BOLD, 24), fill=INK)
    d.text((225, 975), "Miércoles · 4:30 p. m.", font=f(REG, 19), fill=MUTED)
    d.text((75, 1167), "Ejemplo ilustrativo · datos ficticios", font=f(REG, 15), fill=MUTED)
    im.save(OUT / "01-fechas-compartidas.png")


def shared_space():
    im, d = base("02-coordinacion-en-comun.png", 2, "Coordina desde\nun mismo lugar.", "Invita al otro adulto a compartir la organización familiar.")
    d.rounded_rectangle((110, 520, 970, 1115), radius=36, fill=INK)
    rows = [(590, BLUE, "Cuenta adulta", "Acceso personal"), (785, CORAL, "Espacio familiar", "Información compartida"), (980, BLUE, "Invitación", "Otro adulto responsable")]
    for y, color, title, note in rows:
        d.ellipse((165, y, 245, y + 80), fill=color)
        d.ellipse((193, y + 29, 217, y + 53), fill=WHITE)
        d.text((285, y + 5), title, font=f(BOLD, 27), fill=WHITE)
        d.text((285, y + 45), note, font=f(REG, 19), fill="#c4cede")
        if y != rows[-1][0]:
            d.line((205, y + 87, 205, y + 175), fill="#71809a", width=3)
    d.text((160, 1070), "Recorrido ilustrativo · no muestra datos reales", font=f(REG, 14), fill="#c4cede")
    im.save(OUT / "02-coordinacion-en-comun.png")


def plans():
    im, d = base("03-planes-claros.png", 3, "Elige el plan\nque va contigo.", "Precios y cuotas claros antes de contratar.")
    cards = [(115, 500, 965, 665, WHITE, INK, "Gratis", "$0 MXN", "Básico · sin IA · sin anuncios"),
             (115, 690, 965, 855, "#eaf0fc", INK, "Esencial", "$69 MXN / mes", "10 consultas de IA por familia/mes"),
             (115, 880, 965, 1075, INK, WHITE, "Plus", "$139 MXN/mes · $999 MXN/año", "25 consultas de IA por familia/mes")]
    for x1, y1, x2, y2, bg, fg, name, price, note in cards:
        d.rounded_rectangle((x1, y1, x2, y2), radius=24, fill=bg, outline="#dfe3e8" if bg != INK else None, width=2)
        d.text((x1 + 31, y1 + 23), name, font=f(SERIF, 33), fill=fg)
        d.text((x1 + 330, y1 + 32), price, font=f(BOLD, 18 if name == "Plus" else 23), fill=fg)
        d.text((x1 + 32, y1 + 98), note, font=f(REG, 19), fill=fg if bg == INK else MUTED)
    d.text((75, 1135), "Confirma condiciones y precio vigentes en Google Play.", font=f(REG, 16), fill=MUTED)
    im.save(OUT / "03-planes-claros.png")


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    agenda()
    shared_space()
    plans()
    print(f"Social cards created under {OUT}")


if __name__ == "__main__":
    main()
