#!/usr/bin/env python3
"""更新のお知らせに添えるバナー(1200x630)を作る。

    python tools/discord/build_update_banner.py 2026.08.30
    python tools/discord/build_update_banner.py 2026.08.30 --subtitle "対局の演出を|作り直しました" --card lance

ゲームのタイトル画面と同じ、沈む日の前に砂時計が立ち、題字が砂に埋もれた絵。空と砂の色は、立てた砂時計の砂から決まる。
お知らせには画像を2枚添えるため、Discordでは横に並んで左右が切られる。読むものは真ん中の正方形に入れてある。
"""
import argparse

from promo_art import OUT_DIR, draw


def main() -> None:
    parser = argparse.ArgumentParser(description="更新のお知らせ用のバナーを作る")
    parser.add_argument("version", help="表示するバージョン(例 2026.08.30)")
    parser.add_argument("--subtitle", default="", help="何が変わったか。1行13文字まで、「|」で折って2行まで")
    parser.add_argument("--card", default="sand", help="立てる砂時計のid(砂術は立てられない)")
    parser.add_argument("--out", default=str(OUT_DIR / "update_banner.png"))
    args = parser.parse_args()
    draw("banner", args.out, version=args.version, news=args.subtitle, card=args.card)


if __name__ == "__main__":
    main()
