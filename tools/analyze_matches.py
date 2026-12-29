#!/usr/bin/env python3
"""オンライン対戦の記録(match_records)を読んで集計する(GameDesign.md 22章)。

シミュレーションでしか測れていないバランスの数値を、**人が指した対局**と突き合わせる
ための道具。求めたときだけ動かし、自動投稿は行わない(1局ごとに流せばうるさく、
日次でまとめるにはサーバー側の定期実行が要るが、この作品はサーバーを持たない)。

使い方:
    python tools/analyze_matches.py                      # 通算を集計して表示
    python tools/analyze_matches.py --build 20260902-101530
    python tools/analyze_matches.py --days 7 --kind random
    python tools/analyze_matches.py --out out.md --post   # Discordへ投稿する
    python tools/analyze_matches.py --funnel --days 7     # 来た人がどの段階まで進んだか
    python tools/analyze_matches.py --play-time --days 7  # CPU戦・ソロモードの1局の時間
    python tools/analyze_matches.py --surrenders --days 60  # 投了した局の局面
    python tools/analyze_matches.py --sets --days 14      # デッキのカードをセット(set_id)ごとの採用率で

読み取りは匿名サインインで行う(ゲーム本体と同じ経路)。棋譜(actions)は既定では
取得しない。1局あたりの大半を占めるうえ、集計には要らないため。
--surrenders は棋譜を取得し、Godotで再生して投了した時点の局面を作る(tools/replay_match_records.gd)。
"""

import argparse
import json
import os
import re
import subprocess
import sys
import tempfile
import time
import urllib.error
import urllib.request
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
CONFIG = ROOT / "data" / "firebase_config.tres"
CARDS_DIR = ROOT / "data" / "cards"
SET_LIBRARY = ROOT / "scripts" / "data" / "card_set_library.gd"
COLLECTION = "match_records"
PAGE_SIZE = 300
# 集計に要るフィールドだけを取りに行く。actions は1局あたりの大半を占めるため既定では外す。
SUMMARY_FIELDS = [
    "build",
    "version",
    "kind",
    "started_at",
    "finished_at",
    "winner",
    "end_reason",
    "turns",
    "hp_a",
    "hp_b",
    "deck_a",
    "deck_b",
    "player_a",
    "player_b",
    "timeout_turn",
    "timeout_hand",
]
END_REASON_LABELS = {
    "hp": "HPが0",
    "surrender": "投了",
    "timeout": "時間切れ",
    "draw": "引き分け",
}
# 時間切れの局の棋譜の最後の手(scripts/logic/match_action.gd の type)と、その原因。
TIMEOUT_CAUSES = {"timeout": "切断", "time_up": "3回連続の時間切れ"}
FUNNEL_PATH = "stats/funnel"
MATCHES = "matches"
# CPU戦・ソロモードの1局の時間(scripts/net/play_time_service.gd のキーと同じ)。
PLAY_TIME_PATH = "stats/play_time"
PLAY_TIME_KINDS = [("cpu", "CPU戦"), ("solo", "ソロモード")]
PLAY_TIME_BANDS = [("m5", "〜5分"), ("m10", "〜10分"), ("m15", "〜15分"), ("over", "15分より長い")]
# 段階の並び(scripts/net/funnel_service.gd のキーと同じ)。誘導対局を飛ばしてCPU戦へ行く人も
# いて順には通らないため、割合はすべて起動に対して出す。
FUNNEL_STEPS = [
    ("launch", "起動"),
    ("home", "ホーム"),
    ("tutorial_start", "誘導対局を始めた"),
    ("tutorial_clear", "誘導対局を終えた"),
    ("tutorial_skip", "誘導対局を飛ばした"),
    ("match_end", "CPU戦を終えた"),
    ("online_try", "オンラインの入口"),
    ("online_end", "オンライン対戦を終えた"),
    ("daily_puzzle", "今日の1問を始めた"),
    ("gate_start", "関門に挑んだ"),
    ("gate_first_win", "最初の関門の対局に勝った"),
    ("gate_first_lose", "最初の関門の対局に負けた"),
    ("gate_first_quit", "最初の関門の対局を途中で抜けた"),
    ("gate_crossed_1", "関門を1つ越えた"),
    ("gate_crossed_3", "関門を3つ越えた"),
    ("gate_crossed_6", "関門を6つ越えた"),
    ("gate_crossed_10", "関門を10越えた"),
    ("boss_start", "主に挑んだ"),
    ("boss_win", "主を倒した"),
    ("weekly_boss_start", "今週の主に挑んだ"),
    ("weekly_boss_win", "今週の主を倒した"),
    ("gate_return", "別の日にも関門に挑んだ"),
    ("return", "別の日に来た"),
]
# 越えた関門と、最初の関門の対局の強さ(funnel_service.gd の GATE_WON_FORMAT / GATE_START_LEVEL_FORMAT と同じ)。
GATE_WON_PREFIX = "gate_won_"
GATE_LEVEL_PREFIX = "gate_start_lv"
GATE_LEVEL_LABELS = {"1": "初級", "2": "中級", "3": "上級"}
GATES_DIR = ROOT / "data" / "solo_gates"
TUTORIAL_SCRIPT = ROOT / "resources" / "tutorial" / "tutorial_script.tres"
TUTORIAL_STEP_KEY = "tutorial_%02d"
TUTORIAL_SKIP_KEY = "tutorial_skip_%02d"
# 手順の中の通過(funnel_service.gd の TUTORIAL_ARMED_FORMAT / TUTORIAL_DONE_FORMAT と同じ)。
TUTORIAL_ARMED_KEY = "tutorial_%02d_armed"
TUTORIAL_DONE_KEY = "tutorial_%02d_done"
TUTORIAL_TEXT_CHARS = 18
TUTORIAL_SIDES = {"a": "あなた", "b": "CPU", "info": "説明"}
# ランクマッチの最初の待機(funnel_service.gd の RANKED_* と同じ)。割合は待機を始めた人に対して出す。
RANKED_WAIT_SECONDS = [5, 15, 30, 60]
RANKED_STEPS = (
    [("ranked_wait", "待機を始めた")]
    + [("ranked_wait_%d" % s, "%d秒待った" % s) for s in RANKED_WAIT_SECONDS]
    + [
        ("ranked_cpu", "CPU戦へ切り替えた(人と当たらず終えた)"),
        ("ranked_matched", "人と対戦が成立した"),
        ("ranked_cancel", "自分でやめた"),
    ]
    + [("ranked_matched_in_%d" % s, "成立まで%d秒未満" % s) for s in RANKED_WAIT_SECONDS]
    + [("ranked_matched_over", "成立まで%d秒以上" % RANKED_WAIT_SECONDS[-1])]
)
# CPU戦を最初に終えたときの思考レベル(CardCpuStrategy.Difficulty の並び)と、デッキの主な弾。
CPU_LEVEL_PREFIX = "match_end_cpu_lv"
CPU_LEVEL_LABELS = {"0": "初級", "1": "中級", "2": "上級"}
# 初めての起動の時刻(funnel_service.gd の LAUNCH_AT_FORMAT と同じ)。
LAUNCH_AT_FORMAT = "launch_at_%02d"
CPU_SET_PREFIX = "match_end_cpu_set_"
SEASON_REWARD_KEY = "season_reward"
# これに満たないカードは、勝率が偶然で大きく振れるため一覧から省く。
MIN_CARD_SAMPLES = 5
GODOT = os.environ.get("GODOT", "C:/Users/omezi/Documents/Godot_v4.6.2-stable_win64_console.exe")
REPLAY_SCRIPT = "res://tools/replay_match_records.gd"
REPLAY_TIMEOUT = 600
# 先手・後手の表記(記録の "a" が先手)。
SEAT_LABELS = ["先手", "後手"]
# この手数以下で投了した局は「序盤の投了」として分けて数える(1人4手番ずつ)。
EARLY_SURRENDER_TURNS = 8


def read_config():
    text = CONFIG.read_text(encoding="utf-8")
    api_key = re.search(r'api_key\s*=\s*"([^"]+)"', text)
    project = re.search(r'project_id\s*=\s*"([^"]+)"', text)
    if not api_key or not project:
        sys.exit("%s から api_key / project_id を読めませんでした。" % CONFIG)
    return api_key.group(1), project.group(1)


def post_json(url, payload):
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
    )
    with urllib.request.urlopen(request, timeout=30) as response:
        return json.loads(response.read().decode("utf-8"))


def sign_in(api_key):
    """匿名サインイン。ゲーム本体と同じ経路で、読み取りに要るIDトークンだけを得る。"""
    url = "https://identitytoolkit.googleapis.com/v1/accounts:signUp?key=%s" % api_key
    return post_json(url, {"returnSecureToken": True})["idToken"]


def decode(value):
    """FirestoreのValueをPythonの値へ戻す(scripts/net/firestore_codec.gd と同じ対応)。"""
    if "stringValue" in value:
        return value["stringValue"]
    if "integerValue" in value:
        return int(value["integerValue"])
    if "doubleValue" in value:
        return float(value["doubleValue"])
    if "booleanValue" in value:
        return value["booleanValue"]
    if "arrayValue" in value:
        return [decode(item) for item in value["arrayValue"].get("values", [])]
    if "mapValue" in value:
        return dict((k, decode(v)) for k, v in value["mapValue"].get("fields", {}).items())
    return None


def fetch_records(project, token, with_actions):
    """コレクションを丸ごと読む。**クエリで絞らない**のは、複合インデックスを要求せずに
    済ませるため(絞り込みは手元で行う。ゲーム本体のクエリ方針と同じ)。"""
    fields = [] if with_actions else SUMMARY_FIELDS
    return fetch_collection(project, token, COLLECTION, fields)


def fetch_collection(project, token, collection, fields):
    base = (
        "https://firestore.googleapis.com/v1/projects/%s"
        "/databases/(default)/documents/%s" % (project, collection)
    )
    mask = "".join("&mask.fieldPaths=%s" % field for field in fields)
    records = []
    page_token = ""
    while True:
        url = "%s?pageSize=%d%s" % (base, PAGE_SIZE, mask)
        if page_token:
            url += "&pageToken=%s" % page_token
        request = urllib.request.Request(url, headers={"Authorization": "Bearer %s" % token})
        try:
            with urllib.request.urlopen(request, timeout=30) as response:
                body = json.loads(response.read().decode("utf-8"))
        except urllib.error.HTTPError as error:
            detail = error.read().decode("utf-8")[:400]
            sys.exit("読み取りに失敗しました(%d): %s" % (error.code, detail))
        for document in body.get("documents", []):
            record = dict((k, decode(v)) for k, v in document.get("fields", {}).items())
            record["id"] = document["name"].rsplit("/", 1)[-1]
            records.append(record)
        page_token = body.get("nextPageToken", "")
        if not page_token:
            return records


def fetch_stats(project, token, path):
    url = (
        "https://firestore.googleapis.com/v1/projects/%s/databases/(default)/documents/%s"
        % (project, path)
    )
    request = urllib.request.Request(url, headers={"Authorization": "Bearer %s" % token})
    try:
        with urllib.request.urlopen(request, timeout=30) as response:
            body = json.loads(response.read().decode("utf-8"))
    except urllib.error.HTTPError as error:
        if error.code == 404:
            return {}
        sys.exit("読み取りに失敗しました(%d): %s" % (error.code, error.read().decode("utf-8")[:400]))
    return dict((k, decode(v)) for k, v in body.get("fields", {}).items())


def fill_started_at(records, project, token):
    """開始時刻を持たない記録は、リプレイの置き場 matches/{id} が残っていれば
    その created_at で補う(matches はアカウントごとに30件で消えるため、補えるのは残っている間だけ)。"""
    missing = [r for r in records if not float(r.get("started_at") or 0)]
    if not missing:
        return
    created = dict(
        (doc["id"], doc.get("created_at"))
        for doc in fetch_collection(project, token, MATCHES, ["created_at"])
    )
    for record in missing:
        if created.get(record["id"]):
            record["started_at"] = float(created[record["id"]])


def sum_days(days, within_days):
    """日のキーは "d20260925" の形。期間内の日を足し合わせて (合計, 日数) を返す。"""
    if within_days:
        start = time.strftime("d%Y%m%d", time.localtime(time.time() - within_days * 86400))
        days = dict((day, counts) for day, counts in days.items() if day > start)
    totals = Counter()
    for counts in days.values():
        totals.update(counts)
    return totals, len(days)


def ratio_table(totals, steps, base_key, base_label):
    lines = ["| 段階 | 人数 | %sに対して |" % base_label, "|---|---|---|"]
    base = totals.get(base_key, 0)
    for key, label in steps:
        count = totals.get(key, 0)
        ratio = "%.0f%%" % (100.0 * count / base) if base else "—"
        lines.append("| %s | %d | %s |" % (label, count, ratio))
    return lines


def gate_names():
    """関門のid → 名前。"""
    names = {}
    for path in GATES_DIR.glob("*.tres"):
        text = path.read_text(encoding="utf-8")
        names[path.stem] = re.search(r'display_name = "(.*)"', text).group(1)
    return names


def prefixed_table(totals, prefix, head, label_of):
    """キーの先頭が prefix のものを、見出し付きの表にする。無ければ「まだありません」。"""
    rows = sorted(
        (key[len(prefix):], count) for key, count in totals.items() if key.startswith(prefix)
    )
    if not rows:
        return ["(まだありません)"]
    lines = ["| %s | 端末数 |" % head, "|---|---|"]
    lines += ["| %s | %d |" % (label_of(name), count) for name, count in rows]
    return lines


def launch_hour_table(totals):
    """初めての起動の時間帯ごとの人数と割合(12時台=とどめ問題・19時台=カード紹介のショートの直後を比べる)。"""
    counts = [totals.get(LAUNCH_AT_FORMAT % hour, 0) for hour in range(24)]
    total = sum(counts)
    if not total:
        return ["(まだありません)"]
    lines = ["| 時間帯 | 人数 | 割合 |", "|---|---|---|"]
    for hour, count in enumerate(counts):
        lines.append("| %02d時台 | %d | %.0f%% |" % (hour, count, 100.0 * count / total))
    return lines


def tutorial_table(totals):
    """手順ごとに、入った人数(始めた人に対する割合)と、その手順で飛ばした人数を出す。"""
    lines = [
        "| 段階 | 人数 | 始めた人に対して | 反転権を押した | 指して説明が出た | スキップ |",
        "|---|---|---|---|---|---|",
    ]
    base = totals.get("tutorial_start", 0)
    for index, (key, label) in enumerate(tutorial_steps()):
        count = totals.get(key, 0)
        ratio = "%.0f%%" % (100.0 * count / base) if base else "—"
        armed = totals.get(TUTORIAL_ARMED_KEY % index, "—")
        done = totals.get(TUTORIAL_DONE_KEY % index, "—")
        skipped = totals.get(TUTORIAL_SKIP_KEY % index, 0)
        lines.append("| %s | %d | %s | %s | %s | %d |" % (label, count, ratio, armed, done, skipped))
    return lines


def tutorial_steps():
    """台本の手順を (キー, 見出し) で返す。見出しは番号・誰の手か・種類・指示の冒頭。"""
    text = TUTORIAL_SCRIPT.read_text(encoding="utf-8")
    body = text[text.index("steps = ") :]
    steps = []
    for index, chunk in enumerate(re.split(r"\}, \{", body)):
        side = re.search(r'"side": "(\w+)"', chunk)
        kind = re.search(r'"kind": "(\w+)"', chunk)
        words = re.search(r'"text": "([^"]*)"', chunk)
        label = "%02d %s %s %s" % (
            index,
            TUTORIAL_SIDES.get(side.group(1) if side else "", "?"),
            kind.group(1) if kind else "",
            re.sub(r"\\n|[\[\]]", "", words.group(1))[:TUTORIAL_TEXT_CHARS] if words else "",
        )
        steps.append((TUTORIAL_STEP_KEY % index, label))
    return steps


def funnel_report(fields, within_days):
    """段階ごとの人数(起動に対する割合)・誘導対局の手順・ランクマッチの待機・配信先ごと。"""
    totals, day_count = sum_days(fields.get("days", {}), within_days)
    span = "直近%d日" % within_days if within_days else "通算"
    lines = ["## 来た人がどの段階まで進んだか(%s・%d日分)" % (span, day_count), ""]
    lines += ratio_table(totals, FUNNEL_STEPS, "launch", "起動")
    lines += ["", "## 初めての起動の時間帯(端末の現地時刻)", ""]
    lines += launch_hour_table(totals)
    lines += ["", "## 誘導対局の手順ごと(台本を書き換えた日をまたいで比べない)", ""]
    lines += tutorial_table(totals)
    lines += ["", "## ランクマッチの最初の待機", ""]
    lines += ratio_table(totals, RANKED_STEPS, "ranked_wait", "待機を始めた人")
    lines += ["", "## 最初の関門の対局の強さ", ""]
    lines += prefixed_table(totals, GATE_LEVEL_PREFIX, "強さ", lambda n: GATE_LEVEL_LABELS.get(n, n))
    lines += ["", "## 越えた関門(強さを問わず初めて越えた端末の数)", ""]
    gates = gate_names()
    lines += prefixed_table(totals, GATE_WON_PREFIX, "関門", lambda n: gates.get(n, n))
    lines += ["", "## CPU戦を最初に終えたときの思考レベル", ""]
    lines += prefixed_table(totals, CPU_LEVEL_PREFIX, "思考レベル", lambda n: CPU_LEVEL_LABELS.get(n, n))
    lines += ["", "## CPU戦を最初に終えたときのデッキの主な弾", ""]
    sets = set_display_names()
    lines += prefixed_table(totals, CPU_SET_PREFIX, "主な弾", lambda n: sets.get(n, n))
    lines += ["", "- ランクの月末報酬を受け取った端末: %d" % totals.get(SEASON_REWARD_KEY, 0)]
    sites = dict(
        (site, sum_days(days, within_days)[0])
        for site, days in sorted(fields.get("portals", {}).items())
    )
    if sites:
        lines += ["", "## 配信先ごと", ""]
        lines.append("| 段階 | " + " | ".join(sites) + " |")
        lines.append("|---|" + "---|" * len(sites))
        for key, label in FUNNEL_STEPS:
            counts = " | ".join(str(site_totals.get(key, 0)) for site_totals in sites.values())
            lines.append("| %s | %s |" % (label, counts))
    return "\n".join(lines)


def play_time_report(fields, within_days):
    """CPU戦・ソロモードの1局の時間。CPUの手は人より速いため、人どうしの対局の長さそのものではない。"""
    totals, day_count = sum_days(fields.get("days", {}), within_days)
    span = "直近%d日" % within_days if within_days else "通算"
    lines = [
        "## 1局の時間(CPU戦・ソロモード、%s・%d日分)" % (span, day_count),
        "",
        "CPUの手は人より速いため、人どうしの対局の長さそのものではない(目標 10分以内)。",
        "",
        "| 種別 | 局数 | " + " | ".join(label for _, label in PLAY_TIME_BANDS) + " | 平均手数 | 勝率 |",
        "|---|---|" + "---|" * len(PLAY_TIME_BANDS) + "---|---|",
    ]
    for kind, label in PLAY_TIME_KINDS:
        games = totals.get("%s_games" % kind, 0)
        if not games:
            lines.append("| %s | 0 |" % label + " — |" * (len(PLAY_TIME_BANDS) + 2))
            continue
        bands = " | ".join(
            "%d(%.0f%%)" % (totals.get("%s_%s" % (kind, key), 0), 100.0 * totals.get("%s_%s" % (kind, key), 0) / games)
            for key, _ in PLAY_TIME_BANDS
        )
        lines.append(
            "| %s | %d | %s | %.1f手 | %.1f%% |"
            % (
                label,
                games,
                bands,
                float(totals.get("%s_turns" % kind, 0)) / games,
                100.0 * totals.get("%s_wins" % kind, 0) / games,
            )
        )
    return "\n".join(lines)


def card_names():
    names = {}
    for path in sorted(CARDS_DIR.glob("*.tres")):
        text = path.read_text(encoding="utf-8")
        card_id = re.search(r'^id\s*=\s*"([^"]+)"', text, re.M)
        display = re.search(r'^display_name\s*=\s*"([^"]+)"', text, re.M)
        if card_id:
            names[card_id.group(1)] = display.group(1) if display else card_id.group(1)
    return names


def card_set_ids():
    sets = {}
    for path in sorted(CARDS_DIR.glob("*.tres")):
        text = path.read_text(encoding="utf-8")
        card_id = re.search(r'^id\s*=\s*"([^"]+)"', text, re.M)
        set_id = re.search(r'^set_id\s*=\s*"([^"]*)"', text, re.M)
        if card_id:
            sets[card_id.group(1)] = set_id.group(1) if set_id and set_id.group(1) else "(未分類)"
    return sets


def set_display_names():
    text = SET_LIBRARY.read_text(encoding="utf-8")
    pairs = re.findall(r'"id":\s*"([^"]+)",\s*"display_name":\s*"([^"]+)"', text)
    return dict(pairs)


def set_adoption_report(records):
    """デッキ(1局につき2つ)のうち、そのセットのカードを1枚でも入れていた割合と、平均の枚数。"""
    card_sets = card_set_ids()
    names = set_display_names()
    decks = 0
    with_set = Counter()
    copies = Counter()
    for record in records:
        for key in ("deck_a", "deck_b"):
            deck = record.get(key) or []
            if not deck:
                continue
            decks += 1
            per_set = Counter(card_sets.get(card_id, "(未分類)") for card_id in deck)
            for set_id, count in per_set.items():
                with_set[set_id] += 1
                copies[set_id] += count
    if not decks:
        return "デッキのカードIDを持つ対局がありません。"
    lines = [
        "## セット別の採用率(%d デッキ)" % decks,
        "",
        "採用率 = そのセットのカードを1枚でも入れていたデッキの割合。",
        "",
        "| セット | 採用デッキ | 採用率 | 1デッキの平均枚数 |",
        "|---|---|---|---|",
    ]
    for set_id, count in with_set.most_common():
        label = names.get(set_id, set_id)
        lines.append(
            "| %s | %d | %.1f%% | %.1f |" % (label, count, 100.0 * count / decks, copies[set_id] / decks)
        )
    return "\n".join(lines)


def select(records, args):
    picked = records
    if args.build:
        picked = [r for r in picked if r.get("build") == args.build]
    if args.kind:
        picked = [r for r in picked if r.get("kind") == args.kind]
    if args.days:
        since = time.time() - args.days * 86400
        picked = [r for r in picked if float(r.get("finished_at", 0)) >= since]
    if args.exclude_repeats:
        picked = drop_repeats(picked)
    return picked


def drop_repeats(records):
    """同じ2人の対局は最初の1局だけを数える。連戦は同じ構築が繰り返し出るため、
    そのままだと少数のプレイヤーの好みが全体の数字を動かす。"""
    seen = set()
    picked = []
    for record in records:
        pair = frozenset({record.get("player_a", ""), record.get("player_b", "")})
        if pair in seen:
            continue
        seen.add(pair)
        picked.append(record)
    return picked


def duration_line(records):
    minutes = sorted(
        (float(r.get("finished_at", 0)) - float(r.get("started_at", 0))) / 60.0
        for r in records
        if float(r.get("started_at", 0)) > 0 and float(r.get("finished_at", 0)) > float(r.get("started_at", 0))
    )
    if not minutes:
        return "- 1局の時間: 開始時刻を持つ記録がまだ無い"
    return "- 1局の時間: 平均 **%.1f分** / 中央値 %.1f分(目標 10分以内、%d戦)" % (
        sum(minutes) / len(minutes),
        minutes[len(minutes) // 2],
        len(minutes),
    )


# 手数の段(上限の手数, 見出し)。短い局で先手が勝ちすぎていないかを見る(育てた砂時計が活きる前に終わる局)。
TURN_BANDS = ((10, "10手以下"), (15, "11〜15手"), (None, "16手以上"))


def turn_band_line(records):
    parts = []
    lower = 0
    for upper, label in TURN_BANDS:
        band = [
            r
            for r in records
            if int(r.get("turns", 0)) > lower and (upper is None or int(r.get("turns", 0)) <= upper)
        ]
        lower = upper or lower
        if not band:
            parts.append("%s 0戦" % label)
            continue
        first = sum(1 for r in band if r.get("winner") == "a")
        parts.append("%s %d戦(先手 %.0f%%)" % (label, len(band), 100.0 * first / len(band)))
    return "- 手数の分布: " + " / ".join(parts)


def timeout_line(records):
    """時間切れで終わった局の、切れた手番の番号と、その時の手札の枚数の平均。"""
    timed = [r for r in records if r.get("end_reason") == "timeout" and "timeout_turn" in r]
    if not timed:
        return "- 時間切れの内訳: (記録のある局がありません)"
    turns = sum(int(r["timeout_turn"]) for r in timed)
    hands = sum(int(r.get("timeout_hand", 0)) for r in timed)
    return "- 時間切れの内訳(%d戦): 切れた手番 平均%.1f / そのときの手札 平均%.1f枚" % (
        len(timed),
        turns / len(timed),
        hands / len(timed),
    )


def timeout_cause_line(records):
    """時間切れの局を、棋譜の最後の手(感情表現を除く)で切断と連続の時間切れに分ける。棋譜を取得したときだけ出す。"""
    timed = [r for r in records if r.get("end_reason") == "timeout" and r.get("actions")]
    if not timed:
        return []
    causes = Counter()
    for record in timed:
        moves = [a.get("type") for a in record["actions"] if a.get("type") != "emote"]
        causes[TIMEOUT_CAUSES.get(moves[-1] if moves else "", "最後の手が残っていない")] += 1
    return ["- 時間切れの原因: " + " / ".join("%s %d戦" % kv for kv in causes.most_common())]


def overview_lines(records):
    total = len(records)
    first_wins = sum(1 for r in records if r.get("winner") == "a")
    turns = sum(int(r.get("turns", 0)) for r in records)
    reasons = Counter(r.get("end_reason", "hp") for r in records)
    kinds = Counter(r.get("kind", "random") for r in records)
    builds = Counter(r.get("build", "?") for r in records)
    reason_text = " / ".join(
        "%s %d戦(%.1f%%)" % (END_REASON_LABELS.get(k, k), v, 100.0 * v / total)
        for k, v in reasons.most_common()
    )
    return [
        "## オンライン対戦の集計",
        "",
        "- 対局数: **%d**" % total,
        "- 先手勝率: **%.1f%%**(目標 45〜55%%)" % (100.0 * first_wins / total),
        "- 決着手数: **%.1f手**(目標 18〜28手)" % (float(turns) / total),
        turn_band_line(records),
        duration_line(records),
        "- 種別: " + " / ".join("%s %d戦" % (k, v) for k, v in kinds.most_common()),
        "- 決着の要因: " + reason_text,
        timeout_line(records),
        *timeout_cause_line(records),
        "- ビルド: " + " / ".join("%s %d戦" % (k, v) for k, v in builds.most_common(5)),
        "",
    ]


def card_rows(records):
    played = Counter()
    won = Counter()
    for record in records:
        for side, key in (("a", "deck_a"), ("b", "deck_b")):
            for card_id in set(record.get(key) or []):
                played[card_id] += 1
                if record.get("winner") == side:
                    won[card_id] += 1
    rows = [
        (card_id, played[card_id], 100.0 * won[card_id] / played[card_id])
        for card_id in played
        if played[card_id] >= MIN_CARD_SAMPLES
    ]
    rows.sort(key=lambda row: row[2], reverse=True)
    return rows


def summarize(records, names, top):
    if not records:
        return "該当する対局がありません。"
    lines = overview_lines(records)
    rows = card_rows(records)
    if not rows:
        return "\n".join(lines)
    lines += [
        "## カード別(そのカードを入れて戦った勝率)",
        "",
        "**カードの強さそのものではない**(強さの測り方は GameDesign.md 7章の方式による)。",
        "%d戦に満たないカードは省いている。" % MIN_CARD_SAMPLES,
        "",
        "| カード | 採用 | 勝率 |",
        "|---|---|---|",
    ]
    head = rows[:top]
    for card_id, count, rate in head:
        lines.append("| %s | %d | %.1f%% |" % (names.get(card_id, card_id), count, rate))
    if len(rows) > top:
        lines.append("| … | | |")
        for card_id, count, rate in rows[-top:]:
            lines.append("| %s | %d | %.1f%% |" % (names.get(card_id, card_id), count, rate))
    return "\n".join(lines)


def replay_records(records):
    """棋譜をGodotで再生し、id ごとの終局の局面を返す(tools/replay_match_records.gd)。"""
    with tempfile.TemporaryDirectory() as work:
        source = Path(work) / "records.json"
        result = Path(work) / "replayed.json"
        source.write_text(json.dumps(records, ensure_ascii=False), encoding="utf-8")
        subprocess.run(
            [GODOT, "--headless", "--path", str(ROOT), "--script", REPLAY_SCRIPT, "--",
             "in=%s" % source, "out=%s" % result],
            check=True,
            capture_output=True,
            timeout=REPLAY_TIMEOUT,
        )
        return dict((r["id"], r) for r in json.loads(result.read_text(encoding="utf-8")))


def player_labels(records):
    """プレイヤーIDは出さず、対局数の多い順に P1, P2 … と呼ぶ(同じ人の投了が偏っていないかを見るため)。"""
    counts = Counter()
    for record in records:
        counts.update([record.get("player_a", ""), record.get("player_b", "")])
    return dict((uid, "P%d" % (i + 1)) for i, (uid, _) in enumerate(counts.most_common()))


def surrender_row(record, replay, labels):
    loser = 1 if record.get("winner") == "a" else 0
    date = time.strftime("%m/%d", time.localtime(float(record.get("finished_at", 0))))
    player = labels.get(record.get("player_%s" % "ab"[loser], ""), "?")
    head = "| %s | %s | %s %s | %d |" % (
        date, record.get("version", "?"), SEAT_LABELS[loser], player, int(record.get("turns", 0))
    )
    if not replay.get("replayed"):
        return head + " 再生できない(今のプールに無いカードを含む) |||||||"
    own, foe = replay["sides"][loser], replay["sides"][1 - loser]
    timing = "自分" if replay["current_side"] == loser else "相手"
    recent = "、".join(
        "%s%s" % ("" if play["side"] == loser else "相:", play["card"]) for play in replay["recent_plays"]
    )
    return head + " %s | %d/%d(%+d) | %d/%d | %d/%d | %d/%d | %s | %s |" % (
        timing,
        own["hp"], foe["hp"], own["hp"] - foe["hp"],
        len(own["units"]), len(foe["units"]),
        own["attack"], foe["attack"],
        own["hand"], foe["hand"],
        recent or "—",
        "○" if replay["matches"] else "×",
    )


def surrender_report(records, replays):
    """投了した局の局面(手数・HP差・駒の数・直前に出たカード)。数字はすべて投了した側から見る。"""
    surrenders = [r for r in records if r.get("end_reason") == "surrender"]
    labels = player_labels(records)
    lines = [
        "## 投了した局(%d局 / 全%d局)" % (len(surrenders), len(records)),
        "",
        "数字は「投了した側 / 相手」。手番は投了した時点で指していた側。",
        "直前に出たカードは直近2手番ぶんで、「相:」は相手が出したもの。",
        "再生一致 × は、今のカードで再生した局面が記録の最終HP・手数と合わない局(カードの数値が記録の版から変わった)。",
        "",
        "| 日付 | 版 | 投了した側 | 手数 | 手番 | HP(差) | 駒 | 盤面の攻撃力 | 手札 | 直前に出たカード | 再生一致 |",
        "|---|---|---|---|---|---|---|---|---|---|---|",
    ]
    for record in sorted(surrenders, key=lambda r: float(r.get("finished_at", 0))):
        lines.append(surrender_row(record, replays.get(record["id"], {}), labels))
    lines += ["", "### まとめ", ""] + surrender_summary(surrenders, replays, labels)
    return "\n".join(lines)


def surrender_summary(surrenders, replays, labels):
    if not surrenders:
        return ["- 投了した局はない"]
    early = sum(1 for r in surrenders if int(r.get("turns", 0)) <= EARLY_SURRENDER_TURNS)
    seats = Counter(SEAT_LABELS[1 if r.get("winner") == "a" else 0] for r in surrenders)
    people = Counter(labels.get(r.get("player_%s" % ("b" if r.get("winner") == "a" else "a"), ""), "?") for r in surrenders)
    trusted = [r for r in surrenders if replays.get(r["id"], {}).get("matches")]
    behind = 0
    foe_cards = Counter()
    for record in trusted:
        replay = replays[record["id"]]
        loser = 1 if record.get("winner") == "a" else 0
        if replay["sides"][loser]["hp"] < replay["sides"][1 - loser]["hp"]:
            behind += 1
        foe_cards.update(p["card"] for p in replay["recent_plays"] if p["side"] != loser)
    lines = [
        "- %d手以下で投了: %d局 / それより後: %d局" % (EARLY_SURRENDER_TURNS, early, len(surrenders) - early),
        "- 投了した側: " + " / ".join("%s %d局" % kv for kv in seats.most_common()),
        "- 投了した人: " + " / ".join("%s %d局" % kv for kv in people.most_common()),
        "- 再生が記録と一致した局: %d局(以下はこの局だけで数える)" % len(trusted),
        "- HPで負けていた局: %d局 / %d局" % (behind, len(trusted)),
    ]
    if foe_cards:
        lines.append("- 投了の直前に相手が出したカード: " + "、".join("%s %d" % kv for kv in foe_cards.most_common()))
    return lines


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--build", default="", help="このビルドIDの対局だけを集計する")
    parser.add_argument("--kind", choices=["random", "room"], default="", help="対局の種別で絞る")
    parser.add_argument("--days", type=int, default=0, help="直近この日数だけを集計する")
    parser.add_argument("--top", type=int, default=15, help="カード別に出す件数")
    parser.add_argument(
        "--exclude-repeats", action="store_true", help="同じ2人の対局は最初の1局だけ数える"
    )
    parser.add_argument(
        "--funnel", action="store_true", help="対局ではなく、来た人の段階ごとの人数を出す"
    )
    parser.add_argument(
        "--play-time", action="store_true", help="CPU戦・ソロモードの1局の時間を出す"
    )
    parser.add_argument(
        "--sets", action="store_true", help="デッキのカードをセット(set_id)ごとの採用率で集計して足す"
    )
    parser.add_argument("--with-actions", action="store_true", help="棋譜も取得し、時間切れの原因を分けて出す(重い)")
    parser.add_argument(
        "--surrenders", action="store_true", help="投了した局を棋譜から再生して局面を出す(棋譜を取得する)"
    )
    parser.add_argument("--out", default="", help="集計をこのファイルへ書き出す")
    parser.add_argument("--post", action="store_true", help="Discordへ投稿する(--out が要る)")
    args = parser.parse_args()

    api_key, project = read_config()
    token = sign_in(api_key)
    if args.funnel:
        report = funnel_report(fetch_stats(project, token, FUNNEL_PATH), args.days)
    elif args.play_time:
        report = play_time_report(fetch_stats(project, token, PLAY_TIME_PATH), args.days)
    else:
        records = fetch_records(project, token, args.with_actions or args.surrenders)
        fill_started_at(records, project, token)
        picked = select(records, args)
        report = summarize(picked, card_names(), args.top)
        if args.sets:
            report += "\n\n" + set_adoption_report(picked)
        if args.surrenders and picked:
            report += "\n\n" + surrender_report(picked, replay_records(picked))
    print(report)

    if args.out:
        Path(args.out).write_text(report, encoding="utf-8")
    if args.post:
        if not args.out:
            sys.exit("--post には --out が要ります(投稿する本文のファイルを指定してください)。")
        subprocess.run(
            [sys.executable, str(ROOT / "tools" / "discord" / "discord_post.py"), args.out],
            check=True,
        )


if __name__ == "__main__":
    main()
