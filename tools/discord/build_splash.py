#!/usr/bin/env python3
"""ゲームの起動画面の絵(assets/boot/splash.png)を作る。

    python tools/discord/build_splash.py    サンドの砂時計の絵か、砂の色を直したら回す

日の前にサンドの砂時計が立ち、下に題字がある絵。地の色は project.godot の boot_splash/bg_color が塗る。
砂時計は Godot に描かせる(`tools/export_splash_vessel.gd`)。実際に描いた画素を読むので --headless は付けない。
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image

from promo_art import ROOT, draw  # tools/ を読めるようにするので、下の2つより先に読む

from build_share_art import save_straight
from build_wiki import GODOT

EXPORT_SCRIPT = "res://tools/export_splash_vessel.gd"
VESSEL_SIZE = (440, 560)
OUT = ROOT / "assets" / "boot" / "splash.png"
GODOT_TIMEOUT = 100


def main() -> None:
    with tempfile.TemporaryDirectory() as folder:
        vessel = export_vessel(Path(folder))
        draw("splash", OUT, art=vessel.as_posix())


def export_vessel(folder: Path) -> Path:
    command = [GODOT, "--path", str(ROOT), "--script", EXPORT_SCRIPT, "--", f"--out={folder.as_posix()}"]
    done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace", timeout=GODOT_TIMEOUT)
    vessel = folder / "sand.png"
    if not vessel.exists():
        sys.exit(f"砂時計の書き出しに失敗\n{done.stdout}{done.stderr}")
    save_straight(vessel, vessel)
    with Image.open(vessel) as image:
        small = image.resize(VESSEL_SIZE, Image.LANCZOS)
    small.save(vessel)
    return vessel


if __name__ == "__main__":
    main()
