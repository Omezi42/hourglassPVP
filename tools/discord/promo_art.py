"""Discord で使う画像と、ゲームの起動画面を `draw_promo.js` に描かせる。`build_update_banner.py` などが使う。"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools"))

from build_card_art import node_env  # noqa: E402

DRAW_SCRIPT = ROOT / "tools" / "discord" / "draw_promo.js"
OUT_DIR = ROOT / "tools" / "discord" / "out"


def draw(kind, out, **options):
    """kind は banner / spotlight / icon / splash。描けないとき(文が長い・無いカード)は理由を出して止まる。"""
    out = Path(out)
    out.parent.mkdir(parents=True, exist_ok=True)
    command = ["node", str(DRAW_SCRIPT), kind, str(out), json.dumps(options, ensure_ascii=False)]
    done = subprocess.run(command, env=node_env(), capture_output=True, text=True, encoding="utf-8")
    if done.returncode:
        sys.exit(f"描けない: {done.stderr.strip()}")
    print(f"書き出しました: {out}")
