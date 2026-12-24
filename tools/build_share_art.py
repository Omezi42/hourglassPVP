#!/usr/bin/env python3
"""共有リンクの画像(functions/deck_sheet_canvas.js・replay_card_canvas.js)が使う絵と書体をそろえる(Architecture.md 10.21節)。

  python tools/build_share_art.py    カードを足すか、器・紋章・砂の色・見出しの書体を直したら回す

`functions/` の外にあるファイルは Cloud Functions へデプロイされないため、`functions/` の中へ書き出してコミットする。
"""
import shutil
import subprocess
import sys
import tempfile
from pathlib import Path

from fontTools.ttLib import TTFont
from PIL import Image

from build_wiki import GODOT, ICON_ENTRY, MINCHO, PROFILE_LIBRARY, ROOT, SHARE_ART, WEBP_QUALITY

FONTS = ROOT / "functions" / "fonts"
EXPORT_SCRIPT = "res://tools/export_share_art.gd"


def main():
    with tempfile.TemporaryDirectory() as folder:
        shots = Path(folder)
        command = [GODOT, "--path", str(ROOT), "--script", EXPORT_SCRIPT, "--", "--out=%s" % shots.as_posix()]
        done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace")
        report = [line for line in done.stdout.splitlines() if line.startswith("share art:")]
        if not report:
            sys.exit("書き出しに失敗\n%s" % (done.stdout + done.stderr))
        shutil.rmtree(SHARE_ART, ignore_errors=True)
        (SHARE_ART / "icons").mkdir(parents=True)
        for shot in sorted(shots.glob("*.png")):
            save_straight(shot, SHARE_ART / (shot.stem + ".webp"))
        shutil.copy(shots / "palettes.json", SHARE_ART)
    write_icons()
    write_title_font()
    print(report[0])


def save_straight(source, target):
    """透けた地へ描いた画素は、色に不透明度が掛かっている。そのまま貼ると縁が黒ずむので割り戻す。"""
    with Image.open(source) as image:
        pixels = Image.frombytes("RGBa", image.size, image.convert("RGBA").tobytes())
    pixels.convert("RGBA").save(target, quality=WEBP_QUALITY)


def write_icons():
    for icon_id, res_path in ICON_ENTRY.findall(PROFILE_LIBRARY.read_text(encoding="utf-8")):
        with Image.open(ROOT / res_path) as image:
            image.convert("RGBA").save(SHARE_ART / "icons" / (icon_id + ".webp"), quality=WEBP_QUALITY)


def write_title_font():
    """見出しの書体は使う字だけを切り出したものなので、持っている字の一覧を添える。"""
    source = ROOT / "assets" / "fonts" / (MINCHO + ".ttf")
    shutil.copy(source, FONTS)
    shutil.copy(source.parent / "LICENSE_ZenOldMincho.txt", FONTS)
    letters = "".join(chr(code) for code in sorted(TTFont(source).getBestCmap()) if chr(code).isprintable())
    (FONTS / (MINCHO + ".txt")).write_text(letters, encoding="utf-8", newline="")


if __name__ == "__main__":
    main()
