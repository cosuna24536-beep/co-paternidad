"""Genera la narración (es-MX) con la voz local de Piper y guarda duraciones en src/vo.json."""
import json
import subprocess
import wave
from pathlib import Path

MODEL = Path("D:/10_Modelos_OpenSource_Generacion_Imagenes/piper/es_MX-ald-medium/es_MX-ald-medium.onnx")
LINES = {
    "r1_1": "¿Dónde quedó lo que acordamos?",
    "r1_2": "Un chat no es una agenda.",
    "r1_3": "Fechas claras.",
    "r1_4": "Cuentas claras.",
    "r1_5": "Y mensajes claros.",
    "r2_1": "Así se coordina la crianza entre dos hogares.",
    "r2_2": "El calendario ya sabe a quién le toca cada semana.",
    "r2_3": "Registra cada gasto con su comprobante.",
    "r2_4": "Y antes de enviar un mensaje difícil, el asistente te propone un tono neutral.",
    "r2_5": "Coparenting Eme Equis. Gratis en Google Play.",
}
HERE = Path(__file__).parent
OUT = HERE / "public" / "vo"

OUT.mkdir(parents=True, exist_ok=True)
durations = {}
for key, text in LINES.items():
    raw = OUT / f"{key}.raw.wav"
    # texto por archivo: por stdin Windows rompe los acentos
    txt = OUT / f"{key}.txt"
    txt.write_text(text, encoding="utf-8")
    path = OUT / f"{key}.wav"
    subprocess.run(
        ["python", "-m", "piper", "-m", str(MODEL), "-i", str(txt), "-f", str(raw), "--sentence-silence", "0.12", "--length-scale", "0.9"],
        check=True,
    )
    txt.unlink()
    # recorta el silencio de inicio y fin y normaliza el volumen
    trim = "silenceremove=start_periods=1:start_threshold=-45dB"
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-i", str(raw), "-af", f"{trim},areverse,{trim},areverse,loudnorm=I=-16:TP=-1.5", "-ar", "48000", str(path)],
        check=True,
    )
    raw.unlink()
    with wave.open(str(path), "rb") as wav:
        durations[key] = round(wav.getnframes() / wav.getframerate(), 2)
(HERE / "src" / "vo.json").write_text(json.dumps(durations, indent=2) + "\n", encoding="utf-8")
print(durations)
