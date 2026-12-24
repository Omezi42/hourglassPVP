"""攻略サイト(GameDesign.md 32章 / Architecture.md 10.21節)を build/wiki/ へ組み立てる。

  python tools/build_wiki.py                    公開用。器の形がそろっていないカードがあれば止まる
  python tools/build_wiki.py --allow-missing    手元で見る用。形や絵の無いカードには代わりを置き、影あての割り振りも保存しない
  python tools/build_wiki.py --accept-sources   engine.js をゲームの描画に合わせ直したあと、元のハッシュを控え直す

--sample DIR を渡すと、DIR の public_stats の JSON を sample/ へ写す(手元で ?sample を付けて確かめる用)。
"""

import argparse
import base64
import hashlib
import html
import json
import os
import random
import re
import shutil
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime, timedelta, timezone
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "wiki"
OUT = ROOT / "build" / "wiki"
DATA = ROOT / "build" / "wiki_data"
TOME_CACHE = ROOT / "build" / "wiki_tome_cache"
GODOT = os.environ.get("GODOT", r"C:\Users\omezi\Documents\Godot_v4.6.2-stable_win64_console.exe")
EXPORT_SCRIPT = "res://tools/export_wiki_data.gd"
SITE_NAME = "砂時計アリーナ図鑑"
SITE_URL = "https://sunadokei-arena-wiki.pages.dev"
CARD_ART = ROOT / "functions" / "data" / "card_art"
EMBLEMS = ROOT / "assets" / "hourglasses" / "emblems"
# engine.js が書き写しているゲームの描画。変わったら engine.js も直す
ENGINE_SOURCES = [
    "resources/shaders/hourglass/glass.gdshader",
    "resources/shaders/hourglass/skin.gdshader",
    "resources/shaders/sand/front.gdshader",
    "resources/shaders/sand/front_lib.gdshaderinc",
    "resources/shaders/sand/sky.gdshader",
    "scripts/logic/hourglass_sand_levels.gd",
]
SOURCE_HASHES = ROOT / "tools" / "wiki_sources.json"
# ゲームが pck に入れて配っている公開の Web API キー。サイトのログインが同じ認証を使う。
FIREBASE_CONFIG = ROOT / "data" / "firebase_config.tres"
# プレイヤーのアイコン(id → res:// のパス)と称号の表示名。共有リプレイの埋め込み画像が icons/{id}.webp を、
# ランキングのページがアイコンと data/profile.json の称号を読む。
PROFILE_LIBRARY = ROOT / "scripts" / "data" / "user_profile_library.gd"
TITLE_ENTRY = re.compile(r'"(\w+)":\s*\{\s*"name":\s*"[^"]*",\s*"display":\s*"([^"]*)"')
ICON_ENTRY = re.compile(r'"(\w+)":\s*\{\s*"name":\s*"[^"]*",\s*"path":\s*"res://([^"]+)"')
# card_art(720x400)のうち、砂時計・砂術の絵が描かれている左の枠。
THUMB_BOX = (28, 86, 250, 376)
WEBP_QUALITY = 82
# 影あての割り振り。日付 → カードのid
SHADOW_DAYS = ROOT / "tools" / "wiki_shadow_days.json"
SHADOW_AHEAD = 60
# 今日の1問。schedule.json の id は問題集(puzzles.json)の番号(1から)
PUZZLE_BOOK = ROOT / "tools" / "shorts" / "puzzles.json"
PUZZLE_SCHEDULE = ROOT / "tools" / "shorts" / "schedule.json"
TOME_RULES = ["data/cards/*.tres", "scripts/logic/**/*.gd", "tools/shorts/first_moves.gd", "tools/shorts/puzzle_solver.gd"]
TOME_WORKERS = 4
# --allow-missing のときに調べる問題の数
PREVIEW_PUZZLES = 3
JST = timezone(timedelta(hours=9))
BASE_CARD = "sand"
COLOR_NAMES = {"cost": "cost", "attack": "atk", "health": "hp", "select": "select", "foe": "foe", "good": "good"}


def build(sample_dir, allow_missing):
    check_sources()
    shutil.rmtree(DATA, ignore_errors=True)
    today = datetime.now(JST).date()
    puzzles = upcoming_puzzles(today, PREVIEW_PUZZLES if allow_missing else None)
    with ThreadPoolExecutor(TOME_WORKERS + 1) as pool:
        base = pool.submit(export, DATA)
        solving = pool.submit(solve_puzzles, puzzles, pool)
        base.result()
        solving.result()
    cards = read_json(DATA / "cards.json")["cards"]
    drawn = {path.stem for path in (DATA / "forms").glob("*.json")}
    if not allow_missing:
        check_complete(cards, drawn)
    shutil.rmtree(OUT, ignore_errors=True)
    # Godotが絵を取り込んで .import を作り、サイトと一緒に上がるのを防ぐ
    (OUT.parent / ".gdignore").touch()
    shutil.copytree(SOURCE, OUT, ignore=shutil.ignore_patterns(".gdignore"))
    shutil.copytree(DATA, OUT / "data")
    fill_forms([card for card in cards if card["id"] not in drawn])
    write_json(OUT / "data" / "days.json", plan_days(cards, drawn, puzzles, today, keep=not allow_missing))
    write_colors()
    write_entries(cards, puzzles)
    export_art(cards)
    export_icons()
    export_profile()
    if sample_dir:
        shutil.copytree(sample_dir, OUT / "sample")
    print("wiki built: %d cards, %d puzzles -> %s" % (len(cards), len(puzzles), OUT))


def read_json(path):
    return json.loads(path.read_text(encoding="utf-8"))


def write_json(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, separators=(",", ":")), encoding="utf-8")


def export(out, *options):
    command = [GODOT, "--headless", "--path", str(ROOT), "--script", EXPORT_SCRIPT, "--", "--out=%s" % out.as_posix(), *options]
    done = subprocess.run(command, capture_output=True, text=True, encoding="utf-8", errors="replace")
    if done.returncode or "wiki data:" not in done.stdout:
        sys.exit("書き出しに失敗: %s\n%s" % (" ".join(options), done.stdout + done.stderr))


# --- 元のシェーダーとの食い違い ---


def check_complete(cards, drawn):
    """そろっていないものを公開しないための確かめ。作りかけを残さないよう、build/wiki/ に触る前に呼ぶ。"""
    shapes = [card["id"] for card in cards if card["id"] not in drawn]
    pictures = [card["id"] for card in cards if not art_of(card["id"]).exists()]
    if shapes or pictures:
        sys.exit("公開できない: 器の形が%d枚、カードの詳細の絵が%d枚足りない(手元で見るだけなら --allow-missing)" % (len(shapes), len(pictures)))


def source_hashes():
    return {path: hashlib.sha256((ROOT / path).read_bytes().replace(b"\r\n", b"\n")).hexdigest() for path in ENGINE_SOURCES}


def check_sources():
    kept, now = read_json(SOURCE_HASHES), source_hashes()
    changed = [path for path in ENGINE_SOURCES if kept.get(path) != now[path]]
    if changed:
        sys.exit("ゲームの描画が変わった。wiki/js/engine.js を合わせてから --accept-sources で控え直す:\n  " + "\n  ".join(changed))


# --- 今日の1問 ---


def upcoming_puzzles(today, limit):
    """今日から先の 日付 → 問題集の番号。limit を渡すと、近い日からその数だけ。"""
    rows = [row for row in read_json(PUZZLE_SCHEDULE) if row["kind"] == "puzzle"]
    days = sorted((row["date"], int(row["id"])) for row in rows if row["date"] >= today.isoformat())
    return dict(days[:limit])


def solve_puzzles(puzzles, pool):
    """1度調べた問題は控えを使う。カードかルールが変わったら調べ直す。"""
    rules = hashlib.sha256()
    for pattern in TOME_RULES:
        for path in sorted(ROOT.glob(pattern)):
            rules.update(path.read_bytes())
    book = read_json(PUZZLE_BOOK)
    TOME_CACHE.mkdir(parents=True, exist_ok=True)
    kept, missing = {}, []
    for day, number in puzzles.items():
        key = rules.copy()
        key.update(json.dumps([number, book[number - 1]], sort_keys=True).encode())
        kept[day] = TOME_CACHE / ("%s.json" % key.hexdigest())
        if not kept[day].exists():
            missing.append("%s:%d" % (day, number))
    shares = [missing[at::TOME_WORKERS] for at in range(TOME_WORKERS)]
    # 呼び出し元も pool の1本を使っているので、残りの本数だけを同時に走らせる
    for job in [pool.submit(export, DATA, "--only-tome", "--tome=" + ",".join(share)) for share in shares if share]:
        job.result()
    for day, path in kept.items():
        solved = DATA / "tome" / ("%s.json" % day)
        if path.exists():
            solved.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(path, solved)
        else:
            shutil.copy(solved, path)


# --- 影あて ---


def plan_days(cards, drawn, puzzles, today, keep):
    """日付ごとの、影の答えと今日の1問の有無。決まっている日は変えず、全部のカードが1度出るまで同じカードを選ばない。"""
    shadows = read_json(SHADOW_DAYS) if SHADOW_DAYS.exists() else {}
    pool = [card["id"] for card in cards if not card["is_spell"] and card["id"] in drawn]
    dates = [(today + timedelta(days=ahead)).isoformat() for ahead in range(SHADOW_AHEAD + 1)]
    for day in dates:
        if day in shadows:
            continue
        past = [shadows[key] for key in sorted(shadows) if shadows[key] in pool]
        fewest = min(past.count(card) for card in pool)
        shadows[day] = random.choice([card for card in pool if past.count(card) == fewest and card not in past[-1:]] or pool)
    if keep:
        SHADOW_DAYS.write_text(json.dumps(shadows, indent=1, sort_keys=True) + "\n", encoding="utf-8", newline="\n")
    return {day: {"kage": shadows[day], "tome": day in puzzles} for day in dates}


# --- 器の形・色・絵 ---


def fill_forms(missing):
    """形の無いカードに、手元で見る用の代わりを置く。"""
    folder = OUT / "data" / "forms"
    for card in missing:
        if not card["is_spell"]:
            shutil.copy(folder / ("%s.json" % BASE_CARD), folder / ("%s.json" % card["id"]))
            continue
        emblem = EMBLEMS / ("%s.png" % card["id"])
        picture = base64.b64encode((emblem if emblem.exists() else EMBLEMS / ("%s.png" % BASE_CARD)).read_bytes()).decode()
        mark = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 512 512" width="512" height="512"><image href="data:image/png;base64,%s" width="512" height="512"/></svg>'
        write_json(folder / ("%s.json" % card["id"]), {"mark": mark % picture})


def write_colors():
    """全カード共通の色と、カードの色が決まるまでに使うサンドの色。"""
    colors = read_json(DATA / "palettes.json")
    lines = ["--%s: %s;" % (COLOR_NAMES[key], value) for key, value in colors["fixed"].items()]
    camel = lambda key: re.sub(r"_(\w)", lambda found: found.group(1).upper(), key)
    lines += ["--%s: %s;" % (camel(key), value) for key, value in colors["cards"][BASE_CARD].items()]
    (OUT / "css" / "colors.css").write_text(":root {\n  %s\n}\n" % "\n  ".join(lines), encoding="utf-8")


def art_of(card_id):
    return CARD_ART / ("%s.png" % card_id)


def export_art(cards):
    folder = OUT / "art"
    folder.mkdir()

    def shrink(card):
        source = art_of(card["id"])
        with Image.open(source if source.exists() else art_of(BASE_CARD)) as image:
            image = image.convert("RGB")
            image.save(folder / ("%s.webp" % card["id"]), quality=WEBP_QUALITY)
            image.crop(THUMB_BOX).save(folder / ("%s_thumb.webp" % card["id"]), quality=WEBP_QUALITY)

    with ThreadPoolExecutor(TOME_WORKERS) as pool:
        list(pool.map(shrink, cards))


def export_icons():
    folder = OUT / "icons"
    folder.mkdir()
    for icon_id, res_path in ICON_ENTRY.findall(PROFILE_LIBRARY.read_text(encoding="utf-8")):
        with Image.open(ROOT / res_path) as image:
            image.convert("RGBA").save(folder / ("%s.webp" % icon_id), quality=WEBP_QUALITY)


def export_profile():
    titles = dict(TITLE_ENTRY.findall(PROFILE_LIBRARY.read_text(encoding="utf-8")))
    write_json(OUT / "data" / "profile.json", {"titles": titles})
    api_key = re.search(r'api_key = "([^"]+)"', FIREBASE_CONFIG.read_text(encoding="utf-8")).group(1)
    write_json(OUT / "data" / "config.json", {"apiKey": api_key})


# --- ページの入口 ---


def write_entries(cards, puzzles):
    """題名と OGP だけが違う入口。中身は app.js がURLを見て選ぶ。"""
    page = (SOURCE / "index.html").read_text(encoding="utf-8")
    about = re.search(r'<meta name="description" content="([^"]*)">', page).group(1)

    def entry(path, title, text, art=BASE_CARD):
        full = "%s | %s" % (title, SITE_NAME) if title else SITE_NAME
        meta = {"og:type": "website", "og:site_name": SITE_NAME, "og:title": title or SITE_NAME, "og:description": text}
        meta["og:url"] = "%s/%s" % (SITE_URL, path)
        meta["og:image"] = "%s/art/%s.webp" % (SITE_URL, art)
        tags = ['<meta property="%s" content="%s">' % (key, html.escape(value)) for key, value in meta.items()]
        tags.append('<meta name="twitter:card" content="summary_large_image">')
        made = page.replace("<!--OGP-->", "\n  ".join(tags)).replace("<title>%s</title>" % SITE_NAME, "<title>%s</title>" % html.escape(full))
        made = made.replace('content="%s">' % about, 'content="%s">' % html.escape(text), 1)
        target = OUT / ("%s.html" % (path or "index"))
        target.parent.mkdir(exist_ok=True)
        target.write_text(made, encoding="utf-8")

    entry("", "", about)
    entry("kage", "影あて", "影だけを見て、砂時計の名前を当てる。毎日1つ、6回まで。")
    if puzzles:
        entry("tome", "今日の1問", "この手番で相手のHPを0にする、最初の1手を3つから選ぶ。")
    for card in cards:
        kind = "砂術" if card["is_spell"] else "砂時計"
        text = "コスト%dの%s。%s" % (card["cost"], kind, card["describe"] or "総量%d" % card["total_sand"])
        entry("c/%s" % card["id"], card["display_name"], text, card["id"])


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--sample", type=Path, default=None)
    parser.add_argument("--allow-missing", action="store_true")
    parser.add_argument("--accept-sources", action="store_true")
    options = parser.parse_args()
    if options.accept_sources:
        SOURCE_HASHES.write_text(json.dumps(source_hashes(), indent=1) + "\n", encoding="utf-8", newline="\n")
    else:
        build(options.sample, options.allow_missing)
