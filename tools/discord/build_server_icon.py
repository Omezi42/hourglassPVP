#!/usr/bin/env python3
"""Discordサーバーのアイコン(512x512)と、アプリ版のアイコン(tools/app/icon-*.png)を作る。

    python tools/discord/build_server_icon.py

砂時計の上の部屋に日が沈み、下の部屋に砂丘がある絵。
どちらも置かれた先で円や角丸に切り抜かれるため、縁は描かず、絵は円の内側に収める。
一覧では48px、狭い所では32px以下で出るので、形は1つだけにする。
"""
from PIL import Image

from promo_art import OUT_DIR, ROOT, draw

SERVER_ICON = OUT_DIR / "server_icon.png"
APP_DIR = ROOT / "tools" / "app"
APP_SIZES = (192, 512)


def main() -> None:
    draw("icon", SERVER_ICON)
    with Image.open(SERVER_ICON) as icon:
        for size in APP_SIZES:
            out = APP_DIR / f"icon-{size}.png"
            icon.convert("RGB").resize((size, size), Image.LANCZOS).save(out, optimize=True)
            print(f"書き出しました: {out}")


if __name__ == "__main__":
    main()
