#!/usr/bin/env python3
"""Discordサーバーのアイコン(512x512)を作る。

    python tools/discord/build_server_icon.py

砂時計の上の部屋に日が沈み、下の部屋に砂丘がある絵。
Discordは同じアイコンを円と角丸の両方で切り抜くため、縁は描かず、絵は円の内側に収める。
一覧では48px、狭い所では32px以下で出るので、形は1つだけにする。
"""
from promo_art import OUT_DIR, draw


def main() -> None:
    draw("icon", OUT_DIR / "server_icon.png")


if __name__ == "__main__":
    main()
