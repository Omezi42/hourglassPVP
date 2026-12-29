#!/usr/bin/env python3
"""カードの詳細の絵(Discord の /card・攻略サイト)を functions/data/card_art/ へ書き出す(Architecture.md 10.14節)。

  python tools/build_card_art.py          全カード(約1分半)
  python tools/build_card_art.py {id}…    そのカードだけ

器の絵と札の文は `export_card_parts.gd` が書き出し、`functions/card_canvas.js` が1枚の絵にする。
"""
import json
import os
import shutil
import subprocess
import sys
import tempfile
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

from build_share_art import save_straight
from build_wiki import CARD_ART, GODOT, ROOT

EXPORT_SCRIPT = "res://tools/export_card_parts.gd"
DRAW_SCRIPT = ROOT / "tools" / "draw_card_art.js"
WORKERS = 4


def main():
    wanted = sys.argv[1:]
    with tempfile.TemporaryDirectory() as folder:
        parts, made = Path(folder) / "parts", Path(folder) / "made"
        parts.mkdir()
        made.mkdir()
        ids = export_parts(parts, wanted)
        with ThreadPoolExecutor(WORKERS) as pool:
            list(pool.map(straighten, parts.glob("*.png")))
            list(pool.map(lambda share: draw(parts, made, share), [ids[i::WORKERS] for i in range(WORKERS) if ids[i::WORKERS]]))
        # 全カードを描いたときは、いまは無いカードの絵を残さない
        if not wanted:
            shutil.rmtree(CARD_ART, ignore_errors=True)
        CARD_ART.mkdir(exist_ok=True)
        pictures = [Path(shutil.copy(picture, CARD_ART)) for picture in sorted(made.glob("*.webp"))]
    print("card art: %d枚 %.1fMB" % (len(pictures), sum(picture.stat().st_size for picture in pictures) / 1024 / 1024))


def export_parts(parts, wanted):
    """書き出せたカードのidを返す。形の無いカードや、無いidがあれば止める。"""
    command = [GODOT, "--path", str(ROOT), "--script", EXPORT_SCRIPT, "--", "--out=%s" % parts.as_posix()]
    if wanted:
        command.append("--only=%s" % ",".join(wanted))
    done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if ", 0 cards without a form" not in done.stdout:
        sys.exit("書き出しに失敗\n%s" % (done.stdout + done.stderr))
    ids = list(json.loads((parts / "cards.json").read_text(encoding="utf-8"))["cards"])
    unknown = set(wanted) - set(ids)
    if unknown:
        sys.exit("無いカード: %s" % " ".join(sorted(unknown)))
    return ids


def straighten(shot):
    save_straight(shot, shot, compress_level=1)


def draw(parts, made, ids):
    done = subprocess.run(["node", str(DRAW_SCRIPT), str(parts), str(made), *ids], env=node_env(), capture_output=True, text=True, encoding="utf-8")
    if done.returncode:
        sys.exit("描けない\n%s" % done.stderr)


def node_env():
    """`functions/node_modules` は、ワークツリーには無いので元のリポジトリのものを使う。"""
    common = subprocess.run(["git", "rev-parse", "--path-format=absolute", "--git-common-dir"], cwd=ROOT, capture_output=True, text=True, encoding="utf-8")
    return {**os.environ, "NODE_PATH": str(Path(common.stdout.strip()).parent / "functions" / "node_modules")}


if __name__ == "__main__":
    main()
