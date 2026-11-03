"""
run_skill.py — Orquestador principal de skills de campaña CoParenting MX.

Uso:
    python scripts/skills/run_skill.py render reel-1
    python scripts/skills/run_skill.py render reel-2 reel-3
    python scripts/skills/run_skill.py render all
    python scripts/skills/run_skill.py meta reel-1
    python scripts/skills/run_skill.py meta all
    python scripts/skills/run_skill.py all reel-1
    python scripts/skills/run_skill.py all all
    python scripts/skills/run_skill.py check

Comandos:
    render  — Renderiza el video MP4 del reel (requiere Pillow + FFmpeg)
    meta    — Genera SRT, caption.txt y meta.json (solo Python, rápido)
    all     — Ejecuta render + meta
    check   — Verifica dependencias (Python, Pillow, FFmpeg)

Reels disponibles: reel-1, reel-2, reel-3, all
"""
from __future__ import annotations

import sys
import subprocess
import shutil
from pathlib import Path

HERE   = Path(__file__).resolve().parent
RENDER = HERE / "reel_render.py"
META   = HERE / "reel_meta.py"

VALID_REELS  = {"reel-1", "reel-2", "reel-3"}
VALID_CMDS   = {"render", "meta", "all", "check"}


# ── Helpers ───────────────────────────────────────────────────────────────────

def _python() -> str:
    for candidate in ("python", "python3", "py"):
        if shutil.which(candidate):
            return candidate
    return "python"


def _run(script: Path, *args: str) -> int:
    cmd = [_python(), str(script)] + list(args)
    result = subprocess.run(cmd)
    return result.returncode


def _check_deps() -> bool:
    ok = True

    py = _python()
    print(f"Python   : {shutil.which(py) or 'NO ENCONTRADO'}")

    # Pillow
    try:
        import importlib
        importlib.import_module("PIL")
        import PIL  # type: ignore
        print(f"Pillow   : {PIL.__version__}")
    except ImportError:
        print("Pillow   : NO INSTALADO  →  pip install Pillow")
        ok = False

    # FFmpeg
    ffmpeg = shutil.which("ffmpeg")
    if ffmpeg:
        try:
            out = subprocess.run(
                ["ffmpeg", "-version"],
                capture_output=True, text=True,
            )
            version_line = out.stdout.splitlines()[0] if out.stdout else "?"
            print(f"FFmpeg   : {version_line}")
        except Exception:
            print(f"FFmpeg   : {ffmpeg} (versión desconocida)")
    else:
        print("FFmpeg   : NO ENCONTRADO  →  winget install ffmpeg")
        ok = False

    # Fuentes Windows requeridas
    fonts = {
        "Segoe UI":      Path("C:/Windows/Fonts/segoeui.ttf"),
        "Segoe UI Bold": Path("C:/Windows/Fonts/segoeuib.ttf"),
        "Georgia":       Path("C:/Windows/Fonts/georgia.ttf"),
    }
    for name, path in fonts.items():
        status = "OK" if path.exists() else "NO ENCONTRADA"
        print(f"Fuente {name:<14}: {status}")
        if not path.exists():
            ok = False

    # Assets de campaña
    root = HERE.parents[1]
    assets = [
        root / "marketing" / "video-drafts" / "assets" / "brand-mark.png",
        root / "marketing" / "flow-references" / "current-app-calendar-a55.png",
        root / "marketing" / "flow-references" / "current-app-expenses-a55.png",
    ]
    for asset in assets:
        status = "OK" if asset.exists() else "NO ENCONTRADO"
        print(f"Asset {asset.name:<30}: {status}")

    print()
    if ok:
        print("✓ Todo listo para renderizar.")
    else:
        print("✗ Faltan dependencias — revisa los puntos marcados arriba.")
    return ok


def _resolve_reels(target: str) -> list[str]:
    if target == "all":
        return sorted(VALID_REELS)
    if target in VALID_REELS:
        return [target]
    print(f"Reel desconocido: '{target}'. Opciones: {', '.join(sorted(VALID_REELS))}, all")
    sys.exit(1)


# ── Comandos ─────────────────────────────────────────────────────────────────

def cmd_render(reels: list[str]) -> int:
    print(f"\n▶ RENDER: {', '.join(reels)}")
    return _run(RENDER, *reels)


def cmd_meta(reels: list[str]) -> int:
    print(f"\n▶ META: {', '.join(reels)}")
    return _run(META, *reels)


def cmd_all(reels: list[str]) -> int:
    rc = cmd_meta(reels)
    if rc != 0:
        return rc
    return cmd_render(reels)


# ── Entry point ───────────────────────────────────────────────────────────────

def main() -> None:
    args = sys.argv[1:]

    if not args or args[0] not in VALID_CMDS:
        print(__doc__)
        sys.exit(0 if not args else 1)

    command = args[0]

    if command == "check":
        sys.exit(0 if _check_deps() else 1)

    # render / meta / all requieren al menos un reel
    if len(args) < 2:
        print(f"Uso: python run_skill.py {command} <reel-1|reel-2|reel-3|all>")
        sys.exit(1)

    # Puede recibir varios reels o "all"
    reel_targets: list[str] = []
    for arg in args[1:]:
        reel_targets.extend(_resolve_reels(arg))
    reel_targets = sorted(set(reel_targets))

    if command == "render":
        rc = cmd_render(reel_targets)
    elif command == "meta":
        rc = cmd_meta(reel_targets)
    else:  # all
        rc = cmd_all(reel_targets)

    sys.exit(rc)


if __name__ == "__main__":
    main()
