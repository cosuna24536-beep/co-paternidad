"""
reel_meta.py — Generador de metadatos para Reels de campaña CoParenting MX.

Produce:
  - Archivos .srt con timing exacto por escena
  - Archivos .txt con captions listos para Instagram / TikTok
  - Archivo .json con todos los metadatos (para automatización futura)

Uso:
    python scripts/skills/reel_meta.py              # todos los reels
    python scripts/skills/reel_meta.py reel-1       # solo Reel 1
    python scripts/skills/reel_meta.py reel-1 reel-2

Salida: marketing/video-drafts/reels-campana/output/reel-N.srt
                                                    reel-N-caption.txt
                                                    reel-N-meta.json
"""
from __future__ import annotations

import sys
import json
from pathlib import Path
from dataclasses import dataclass, asdict
from typing import List

ROOT = Path(__file__).resolve().parents[2]
OUT  = ROOT / "marketing" / "video-drafts" / "reels-campana" / "output"
OUT.mkdir(parents=True, exist_ok=True)


# ── Tipos ────────────────────────────────────────────────────────────────────

@dataclass
class SrtEntry:
    start: float   # segundos
    end: float
    text: str


@dataclass
class ReelMeta:
    id: str
    title: str
    objective: str
    duration_s: float
    platform: List[str]
    publish_day: str
    srt: List[SrtEntry]
    caption: str
    hashtags: List[str]
    cta_url: str
    notes: str


# ── Datos de cada Reel ───────────────────────────────────────────────────────

REELS: dict[str, ReelMeta] = {

    "reel-1": ReelMeta(
        id="reel-1",
        title="El chat de WhatsApp ya no da para tanto",
        objective="Identificación con el problema — hook de dolor real",
        duration_s=30.0,
        platform=["Instagram Reels", "TikTok", "YouTube Shorts"],
        publish_day="Día 8 (inicio Semana 2) — martes o jueves 7-9 am / 7-9 pm CDMX",
        srt=[
            SrtEntry(0.0,   3.0,  "¿Dónde quedó lo que acordamos?"),
            SrtEntry(3.0,  12.0,  "Horarios, gastos, recibos... todo revuelto"),
            SrtEntry(12.0, 25.0,  "Una agenda para los dos hogares"),
            SrtEntry(25.0, 30.0,  "Gratis para empezar · Disponible en Google Play"),
        ],
        caption=(
            "¿Cuántas veces has buscado una fecha o un acuerdo entre cientos de mensajes? 😮‍💨\n\n"
            "Hay una mejor manera de coordinar dos hogares.\n\n"
            "CoParenting MX: calendario compartido, gastos con recibo y acuerdos en claro. "
            "Sin anuncios. Gratis para empezar.\n\n"
            "Link en bio 👆"
        ),
        hashtags=[
            "#coparentalidad", "#crianzacompartida", "#padresseparados",
            "#organizacionfamiliar", "#CoParentingMX", "#appmexico",
            "#familiasmx", "#mamasolteras", "#papasolteros",
        ],
        cta_url=(
            "https://play.google.com/store/apps/details"
            "?id=com.coparentingmx.app"
            "&utm_source=instagram&utm_medium=social&utm_campaign=lanzamiento-s1"
        ),
        notes=(
            "Producción: grabar scroll de chat real (usar cuenta de demo, sin datos reales). "
            "Subtítulos: activar captions automáticos + revisar con este SRT. "
            "Miniatura: fondo coral con '¿Dónde quedó lo que acordamos?'."
        ),
    ),

    "reel-2": ReelMeta(
        id="reel-2",
        title="3 cosas que sí ayudan al coordinar la crianza",
        objective="Valor educativo — generar guardados (saves) y compartidos",
        duration_s=30.0,
        platform=["Instagram Reels", "TikTok", "YouTube Shorts"],
        publish_day="Día 10 — martes o jueves 7-9 pm CDMX",
        srt=[
            SrtEntry(0.0,   3.0,  "3 cosas que hacen la coordinación mucho más fácil"),
            SrtEntry(3.0,  10.0,  "1. Un calendario que ambos vean — Mismas fechas para los dos"),
            SrtEntry(10.0, 18.0,  "2. Gastos con recibo y balance claro — Sin discusiones por cuentas"),
            SrtEntry(18.0, 26.0,  "3. Acuerdos por escrito — Lo acordado, a la vista"),
            SrtEntry(26.0, 30.0,  "Todo esto en CoParenting MX • Pruébala gratis"),
        ],
        caption=(
            "Cuando la información es compartida, hay menos fricciones. "
            "Guardá esto para cuando lo necesites 📌\n\n"
            "1️⃣ Calendario compartido (mismo horario para los dos)\n"
            "2️⃣ Gastos con comprobante (adiós a las discusiones por cuentas)\n"
            "3️⃣ Acuerdos por escrito (lo acordado, visible para ambos)\n\n"
            "Todo esto está en CoParenting MX. Link en bio."
        ),
        hashtags=[
            "#tipsdecrianza", "#coparentalidad", "#familiasmx",
            "#mamasolteras", "#papasolteros", "#CoParentingMX",
            "#organizacionfamiliar", "#crianzaconsciente",
        ],
        cta_url=(
            "https://play.google.com/store/apps/details"
            "?id=com.coparentingmx.app"
            "&utm_source=instagram&utm_medium=social&utm_campaign=lanzamiento-s1"
        ),
        notes=(
            "Producción: usar capturas reales del calendario y gastos (flow-references). "
            "El formato de lista animada funciona muy bien para guardados. "
            "Miniatura: '3 cosas' en grande sobre fondo azul."
        ),
    ),

    "reel-3": ReelMeta(
        id="reel-3",
        title="Cómo escribirle al otro papá/mamá sin pelear",
        objective="Promover el asistente de IA — demostración de transformación",
        duration_s=30.0,
        platform=["Instagram Reels", "TikTok", "YouTube Shorts"],
        publish_day="Día 13 — martes o viernes 7-9 pm CDMX",
        srt=[
            SrtEntry(0.0,   3.0,  "Antes de mandar ese mensaje..."),
            SrtEntry(3.0,  18.0,  "El asistente de IA reescribe en tono constructivo."),
            SrtEntry(18.0, 24.0,  "Ayuda a redactar. No sustituye asesoría profesional."),
            SrtEntry(24.0, 30.0,  "Descarga CoParenting MX • Gratis en Google Play"),
        ],
        caption=(
            "A veces el problema no es lo que querés decir, sino cómo suena 🧠\n\n"
            "El asistente de IA de CoParenting MX te ayuda a redactar mensajes "
            "en tono neutral. Mismo contenido, menos tensión.\n\n"
            "Nota: es una herramienta de escritura. No sustituye asesoría "
            "legal, psicológica ni mediación profesional.\n\n"
            "Link en bio para descarga gratuita."
        ),
        hashtags=[
            "#comunicacionasertiva", "#coparentalidad", "#crianzaconsciente",
            "#inteligenciaartificial", "#CoParentingMX", "#familiasmx",
            "#mamasolteras", "#papasolteros",
        ],
        cta_url=(
            "https://play.google.com/store/apps/details"
            "?id=com.coparentingmx.app"
            "&utm_source=instagram&utm_medium=social&utm_campaign=lanzamiento-s1"
        ),
        notes=(
            "Producción: grabar pantalla de la app mostrando el asistente reescribiendo. "
            "IMPORTANTE: el disclaimer de 'no sustituye asesoría profesional' "
            "debe aparecer visible en el video, no solo en el caption. "
            "Miniatura: mensaje rojo 'a punto de enviar' con X encima."
        ),
    ),
}


# ── Helpers ───────────────────────────────────────────────────────────────────

def _srt_time(s: float) -> str:
    h, rem = divmod(s, 3600)
    m, sec = divmod(rem, 60)
    ms = int((sec - int(sec)) * 1000)
    return f"{int(h):02d}:{int(m):02d}:{int(sec):02d},{ms:03d}"


def write_srt(reel: ReelMeta) -> Path:
    lines = []
    for i, e in enumerate(reel.srt, 1):
        lines += [str(i), f"{_srt_time(e.start)} --> {_srt_time(e.end)}", e.text, ""]
    path = OUT / f"{reel.id}.srt"
    path.write_text("\n".join(lines), encoding="utf-8")
    return path


def write_caption(reel: ReelMeta) -> Path:
    tags = " ".join(reel.hashtags)
    content = f"{reel.caption}\n\n{tags}\n"
    path = OUT / f"{reel.id}-caption.txt"
    path.write_text(content, encoding="utf-8")
    return path


def write_meta_json(reel: ReelMeta) -> Path:
    data = asdict(reel)
    path = OUT / f"{reel.id}-meta.json"
    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return path


def generate_all_for(reel_id: str):
    if reel_id not in REELS:
        print(f"  Desconocido: {reel_id}")
        return
    reel = REELS[reel_id]
    print(f"\n── {reel.id}: {reel.title}")
    print(f"   Publicar: {reel.publish_day}")

    srt_p     = write_srt(reel)
    cap_p     = write_caption(reel)
    meta_p    = write_meta_json(reel)

    print(f"   SRT     → {srt_p.name}")
    print(f"   Caption → {cap_p.name}")
    print(f"   JSON    → {meta_p.name}")
    print(f"   Notas de producción: {reel.notes[:80]}...")


def print_captions_summary():
    print("\n" + "═" * 60)
    print("CAPTIONS LISTOS PARA COPIAR")
    print("═" * 60)
    for reel in REELS.values():
        print(f"\n── {reel.id}: {reel.title}")
        print(f"   Publicar: {reel.publish_day}")
        print()
        print(reel.caption)
        print()
        print(" ".join(reel.hashtags))
        print()


# ── Entry point ───────────────────────────────────────────────────────────────

def main():
    targets = sys.argv[1:] or list(REELS.keys())
    for t in targets:
        generate_all_for(t)
    print_captions_summary()
    print(f"\nArchivos guardados en: {OUT}")


if __name__ == "__main__":
    main()
