#!/usr/bin/env python3
"""更新のお知らせに添える「目玉の紹介」の画像(1200x630)を作る。

    python tools/discord/build_spotlight.py \
        --title "カードセット「五砂の刻」" \
        --subtitle "総量5をねらうコンボ系5枚" \
        --cards middle phase key cycle crest \
        --out tools/discord/out/spotlight.png

バナーが「何のバージョンか」を示すのに対し、こちらは「何が増えたか」を見せる。両方を1回のお知らせに添える。
カードは砂丘に立ち、コストと名前が付く。空と砂の色は、先頭に書いたカードの砂から決まる。
器の絵は functions/data/share_art/ のもの。無いカードは先に tools/build_share_art.py を回す。
"""
import argparse

from promo_art import OUT_DIR, draw


def main() -> None:
    parser = argparse.ArgumentParser(description="目玉の紹介画像を作る")
    parser.add_argument("--title", required=True, help="見出し(例: カードセット「五砂の刻」)")
    parser.add_argument("--subtitle", default="", help="1行の添え書き")
    parser.add_argument("--cards", nargs="*", default=[], help="紹介するカードのid(8枚まで。5枚までなら1段に大きく並ぶ)")
    parser.add_argument("--out", default=str(OUT_DIR / "spotlight.png"))
    args = parser.parse_args()
    draw("spotlight", args.out, title=args.title, subtitle=args.subtitle, cards=args.cards)


if __name__ == "__main__":
    main()
