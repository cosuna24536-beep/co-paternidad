"""Genera la narración (es-MX) con edge-tts y guarda duraciones en src/vo.json."""
import asyncio
import json
import subprocess
import wave
from pathlib import Path

import aiohttp.connector
import edge_tts

# aiodns no resuelve en algunos entornos Windows; se usa el resolvedor del sistema
aiohttp.connector.DefaultResolver = aiohttp.ThreadedResolver

VOICE = "es-MX-DaliaNeural"
RATE = "+10%"
LINES = {
    "r1_1": "¿Dónde quedó lo que acordamos?",
    "r1_2": "Un chat no es una agenda.",
    "r1_3": "Fechas claras.",
    "r1_4": "Cuentas claras.",
    "r1_5": "Y mensajes claros.",
    "r2_5": "Coparenting eme equis. Gratis en Google Play.",
}
# Reel 2: tono más animado, invitando a usar la app
LIVELY = {
    "r2_1": "¿Compartes la crianza? ¡Organízala así de fácil!",
    "r2_2": "Abre el calendario y mira a quién le toca cada semana.",
    "r2_3": "Registra el gasto, adjunta el comprobante, ¡y listo!",
    "r2_4": "¿Un mensaje difícil? Deja que el asistente te ayude a decirlo en tono neutral.",
    "r2_cta": "Descarga Coparenting eme equis. ¡Empieza gratis hoy!",
}
HERE = Path(__file__).parent
OUT = HERE / "public" / "vo"


async def main():
    OUT.mkdir(parents=True, exist_ok=True)
    durations = {}
    for key, text in {**LINES, **LIVELY}.items():
        lively = key in LIVELY
        raw = OUT / f"{key}.raw.mp3"
        path = OUT / f"{key}.wav"
        await edge_tts.Communicate(
            text, VOICE, rate="+16%" if lively else RATE, pitch="+10Hz" if lively else "+0Hz"
        ).save(str(raw))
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


asyncio.run(main())
