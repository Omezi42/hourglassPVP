#!/usr/bin/env python3
"""Discordサーバーのアイコン(512x512)の案を作る。

    python tools/discord/build_server_icon.py

Discordは同じアイコンを円と角丸の両方で切り抜くため、縁は描かず、絵は円の内側に収める。
一覧では48px、狭い所では32px以下で出るので、形は1つだけにする。
"""
from promo_art import OUT_DIR, draw

# a = 沈む日の前に立つサンド / b = 砂時計の中の砂丘
PLANS = ("a", "b")


def main() -> None:
    for plan in PLANS:
        draw("icon", OUT_DIR / f"server_icon_{plan}.png", plan=plan)


if __name__ == "__main__":
    main()
