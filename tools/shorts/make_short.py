#!/usr/bin/env python3
"""SNS用の縦長ショート(X・YouTube Shorts)を1本、台本から動画まで通しで作る。

    python tools/shorts/make_short.py card <カードid>
    python tools/shorts/make_short.py card all   # 台本のある全カード。書き出し済みは飛ばす(途中から再開できる)
    python tools/shorts/make_short.py puzzle <番号>  # とどめ問題。番号は問題集 puzzles.json の1始まり
    python tools/shorts/make_short.py puzzle all     # 問題集の全問。書き出し済みは飛ばす
    python tools/shorts/make_short.py flip <名前>    # 「ひっくり返す」。台本は flip_lines.json
    python tools/shorts/make_short.py ask <名前>     # 問いから始める。台本は ask_lines.json
    python tools/shorts/make_short.py forge <問数>   # 難しい問題を並列で探して問題集へ足す(60問で1時間ほど)
    python tools/shorts/make_short.py forge-endless <問数>  # 同じ探し方でエンドレスの問題集 data/endless_puzzles.json へ足す
    python tools/shorts/make_short.py recheck-endless all  # カードやルールを変えた後、エンドレスの問題集を測り直して基準外を落とす

1. 台本(ナレーション + 見出し)を tools/shorts/card_lines.json / puzzle_lines.json から組む
2. VOICEVOXエンジンで読み上げる(tools/pv_voice.py)。エンジンが応答しなければ VOICEVOX_ENGINE の run.exe を
   起動して待つ(手で起動するならそのファイルを実行する。黒い窓が開いている間が起動中)
3. Godotで撮る(非ヘッドレス。1080x1920のJPEG連番 + 音声用のAVI)。class_name の登録が古ければ先に --import で直し、
   撮影のログに SCRIPT ERROR が出たら結合せずに止まる(演出が抜けたまま書き出されるため)
4. ffmpegで結合して tools/shorts/out/<種類>_<id>.mp4 へ出す

撮影中はGodotのウィンドウが開く。閉じない。同時に2本走らせない(Pitfalls.md「非ヘッドレスの静止画・動画キャプチャ」)。
"""

import json
import math
import os
import re
import shutil
import subprocess
import sys
import time
import urllib.request
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GODOT = Path(r"C:\Users\omezi\Documents\Godot_v4.6.2-stable_win64_console.exe")
VOICEVOX_ENGINE = Path.home() / "Documents/voicevox-engine/run.exe"
ENGINE_URL = "http://127.0.0.1:50021/version"
ENGINE_BOOT_SECONDS = 120
FFMPEG = Path(os.environ.get("LOCALAPPDATA", "")) / "Microsoft/WinGet/Links/ffmpeg.exe"
OUT_DIR = ROOT / "tools/shorts/out"
WORK_DIR = OUT_DIR / "work"
# 撮影は対局を最後まで進めるため、保存先(user://)を実際の遊びのデータから分ける。
USER_DIR = OUT_DIR / "user"
FPS = 60
# 予約投稿で添付できるのは1本10MB未満(post-shorts Skill)。長い動画ほど1秒あたりを絞って収める。
MAX_MEGABYTES = 9
AUDIO_KBPS = 192
PEAK = 0.84
SCENES = {
    "card": "res://tools/shorts/record_card_short.tscn",
    "puzzle": "res://tools/shorts/record_puzzle_short.tscn",
    "flip": "res://tools/shorts/record_flip_short.tscn",
    "ask": "res://tools/shorts/record_ask_short.tscn",
}
# 問題探しで1問あたりに許す試行。基準を満たす盤面は500回に1つほどで、運の悪い並びでも届くように余らせてある。
TRIES_PER_PUZZLE = 6000
SPEAKER = {"speaker": "ずんだもん", "style": "ノーマル", "speed_scale": 1.3}


def load_json(name: str) -> dict:
    return json.loads((ROOT / "tools/shorts" / name).read_text(encoding="utf-8"))


def card_entry(card_id: str) -> dict:
    """1枚の台本。{cost}・{attack}・{health}(場に出たときの値)には、カードのデータ(data/cards)のいまの数字を入れる。"""
    entry = load_json("card_lines.json")["cards"].get(card_id)
    if entry is None:
        sys.exit(f"card_lines.json に台本がありません: {card_id}")
    data = (ROOT / "data/cards" / f"{card_id}.tres").read_text(encoding="utf-8")

    def number(key: str) -> int:
        found = re.search(rf"^{key} = (\d+)$", data, re.MULTILINE)
        return int(found.group(1)) if found else 0

    attack = number("initial_attack")
    text = json.dumps(entry, ensure_ascii=False)
    for mark, value in (("{cost}", number("cost")), ("{attack}", attack), ("{health}", number("total_sand") - attack)):
        text = text.replace(mark, str(value))
    return json.loads(text)


def card_narration(card_id: str) -> dict:
    entry = card_entry(card_id)
    # 見せ場(2行目の効果の説明)から始め、名前は後から言う。最後の行のあと、盤面が最初へ戻る。
    beats = entry.get("beats") or [
        {"title": entry["heads"][1], "line": entry["lines"][1], "show": "play"},
        {"title": "", "line": entry["lines"][0], "show": "subject"},
        {"title": entry["heads"][1], "line": entry["lines"][2], "show": "again"},
    ]
    extras = {key: entry[key] for key in ("scene", "count") if key in entry}
    return {**SPEAKER, "card": card_id, "beats": beats, "lines": [beat["line"] for beat in beats], **extras}


def flip_narration(name: str) -> dict:
    entry = load_json("flip_lines.json")["flips"].get(name)
    if entry is None:
        sys.exit(f"flip_lines.json に台本がありません: {name}")
    return {**SPEAKER, **entry, "lines": [beat["line"] for beat in entry["beats"]]}


def ask_narration(name: str) -> dict:
    entry = load_json("ask_lines.json")["asks"].get(name)
    if entry is None:
        sys.exit(f"ask_lines.json に台本がありません: {name}")
    return {**SPEAKER, **entry}


# 台本は問題によらず同じ。問題そのもの(局面と正解手順)を台本に同梱して撮影側へ渡す。
PICK_LETTERS = "ABC"


def puzzle_choices(number: str) -> dict:
    """最初の1手の3択を、総当たりのソルバーで作る(puzzle_choices.gd)。"""
    out = WORK_DIR / f"choices_{number}.json"
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    out.unlink(missing_ok=True)
    command = [GODOT, "--headless", "--path", ".", "--script", "res://tools/shorts/puzzle_choices.gd", "--",
               f"--numbers={number}", f"--out={out}"]
    subprocess.run([str(part) for part in command], cwd=ROOT, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    if not out.exists():
        sys.exit(f"問題{number}の3択を作れませんでした")
    return json.loads(out.read_text(encoding="utf-8"))[number]


def move_words(move: dict, form: str, table: dict) -> str:
    """手の言い方。form は puzzle_lines.json の moves の列(label / try / answer / step)。"""
    kind = move["kind"] + ("_at" if move["aim"] else "")
    return table["moves"][kind][form].format(name=move["name"], aim=move["aim"])


def puzzle_narration(number: str) -> dict:
    book = load_json(PUZZLE_BOOK)
    if not number.isdigit() or not 1 <= int(number) <= len(book):
        sys.exit(f"問題集の番号は 1〜{len(book)} で指定してください: {number}")
    puzzle = book[int(number) - 1]
    table = load_json("puzzle_lines.json")
    made = puzzle_choices(number)
    if made["shown"] < 0:
        sys.exit(f"問題{number}は、外れと言い切れる最初の1手が無いため3択にできません")
    choices, wrong, answer = made["choices"], made["choices"][made["shown"]], made["choices"][made["answer"]]
    words = {
        "hp": puzzle["stage"]["foe_hp"], "guards": made["guards"], "left": wrong["left"],
        "wrong": PICK_LETTERS[made["shown"]], "right": PICK_LETTERS[made["answer"]],
        "try": move_words(wrong, "try", table), "answer": move_words(answer, "answer", table),
    }
    lines = dict(table["lines"], **table["special"].get(number, {}))
    ask = "ask" if len(choices) > 2 else "ask_two"
    heads = [card_entry(card_id)["heads"] for card_id in made["cards"]]
    notes = [f"[{name}]　" + effect.replace("\n", "").rstrip("!") for name, effect in heads]
    return {
        **SPEAKER,
        "puzzle": puzzle,
        "head": table["heads"]["guard" if made["guards"] else "plain"].format(**words),
        "choices": [dict(choice, label=move_words(choice, "label", table)) for choice in choices],
        "answer": made["answer"],
        "shown": made["shown"],
        "notes": ["|".join(notes[i:i + 2]) for i in range(0, len(notes), 2)],
        "steps": [f"{i + 1}手目　{move_words(step, 'step', table)}" for i, step in enumerate(made["steps"])],
        "lines": [lines[key].format(**words) for key in (ask, "try", "miss", "answer", "finish")],
    }


def targets(kind: str) -> list:
    if kind == "card":
        return list(load_json("card_lines.json")["cards"])
    if kind == "flip":
        return list(load_json("flip_lines.json")["flips"])
    if kind == "ask":
        return list(load_json("ask_lines.json")["asks"])
    return [str(n) for n in range(1, len(load_json(PUZZLE_BOOK)) + 1)]


# 問題探し(puzzle_forge.gd)は1問に数分かかるため、CPUのコア数に合わせて並列で回し、
# 見つかった問題を問題集の末尾へ足す(既存の番号は動かさない)。
# とどめ問題とエンドレスの問題集は重ねない(エンドレスで今日の1問の答えを先に知らないため)。
def forge(count: int, book_path: Path) -> None:
    workers = forge_workers()
    per_worker = math.ceil(count / workers)
    base_seed = int(time.time())
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    outs = [WORK_DIR / f"forge_{i}.json" for i in range(workers)]
    procs = []
    for i, out in enumerate(outs):
        out.unlink(missing_ok=True)
        procs.append(start_forge(
            [f"--count={per_worker}", f"--seed={base_seed + i}", f"--out={out}", f"--tries={per_worker * TRIES_PER_PUZZLE}"],
            out.with_suffix(".log")))
    print(f"{workers}並列で {per_worker}問ずつ探しています…", flush=True)
    for proc in procs:
        proc.wait()
    book = json.loads(book_path.read_text(encoding="utf-8")) if book_path.exists() else []
    known = {signature(entry["stage"]) for path in FORGE_BOOKS.values() if path.exists()
             for entry in json.loads(path.read_text(encoding="utf-8"))}
    added = 0
    for out in outs:
        if not out.exists():
            continue
        for entry in json.loads(out.read_text(encoding="utf-8")):
            if signature(entry["stage"]) in known:
                continue
            known.add(signature(entry["stage"]))
            book.append(entry)
            added += 1
        out.unlink()
    book_path.write_text(json.dumps(book, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8", newline="\n")
    print(f"問題集へ {added}問を足しました(計 {len(book)}問)")
    if added < count:
        print(f"頼まれた{count}問に {count - added}問足りません(試行の上限に届いた)。もう一度回すと別の盤面を探します")


# 問題集を分けて並列に測り直し、元の並びのままつなぐ。1本でも最後まで測れなければ問題集を書き換えない。
def recheck(book_path: Path) -> None:
    book = json.loads(book_path.read_text(encoding="utf-8"))
    workers = forge_workers()
    WORK_DIR.mkdir(parents=True, exist_ok=True)
    size = math.ceil(len(book) / workers)
    parts = [book[at:at + size] for at in range(0, len(book), size)]
    outs = [WORK_DIR / f"recheck_{i}.json" for i in range(len(parts))]
    procs = []
    for part, out in zip(parts, outs):
        out.write_text(json.dumps(part, ensure_ascii=False), encoding="utf-8")
        procs.append(start_forge(["--recheck", f"--out={out}"], out.with_suffix(".log")))
    print(f"{len(parts)}並列で {len(book)}問を測り直しています…", flush=True)
    kept = []
    failed = []
    for part, out, proc in zip(parts, outs, procs):
        proc.wait()
        lines = out.with_suffix(".log").read_text(encoding="utf-8", errors="replace").splitlines()
        if not any(line.startswith(f"再検査 {len(part)} 問中") for line in lines):
            failed.append(out.with_suffix(".log").name)
            continue
        print("\n".join(line for line in lines if line.startswith(("落とす", "直す"))))
        kept += json.loads(out.read_text(encoding="utf-8"))
    if failed:
        sys.exit(f"最後まで測れなかったため、問題集は書き換えていません: {' '.join(failed)}({WORK_DIR})")
    book_path.write_text(json.dumps(kept, ensure_ascii=False, indent="\t") + "\n", encoding="utf-8", newline="\n")
    print(f"{len(book)}問中 {len(kept)}問を残しました")


def forge_workers() -> int:
    return max(1, (os.cpu_count() or 2) - 2)


def start_forge(args: list, log: Path) -> subprocess.Popen:
    command = [str(GODOT), "--headless", "--path", ".", "--script", "res://tools/shorts/puzzle_forge.gd", "--", *args]
    with log.open("wb") as file:
        return subprocess.Popen(command, cwd=ROOT, stdout=file, stderr=subprocess.STDOUT)


def signature(stage: dict) -> str:
    return json.dumps([int(stage["mana"]), stage["hand_ids"], stage["own_units"], stage["foe_units"]])


NARRATIONS = {"card": card_narration, "puzzle": puzzle_narration, "flip": flip_narration, "ask": ask_narration}
PUZZLE_BOOK = "puzzles.json"
FORGE_BOOKS = {"forge": ROOT / "tools/shorts" / PUZZLE_BOOK, "forge-endless": ROOT / "data/endless_puzzles.json"}


# 音量を持ち上げ(dB)、はみ出す山は PEAK で頭打ちにする。
def louder(gain_db: float) -> str:
    return f"volume={gain_db}dB,alimiter=limit={PEAK}:level=disabled"


def run(command: list) -> None:
    print("$", " ".join(str(part) for part in command), flush=True)
    subprocess.run([str(part) for part in command], cwd=ROOT, check=True)


# tools/check.sh と同じ判定。.godot はgit管理外のため、新しい worktree や class_name を足した直後は登録が古く、
# そのクラスを使うスクリプトがパースに失敗したまま撮影が進む。
def ensure_class_cache() -> None:
    listed = subprocess.run(
        ["git", "ls-files", "scripts/*.gd", "tools/*.gd", "tools/**/*.gd"],
        cwd=ROOT, check=True, capture_output=True, text=True, encoding="utf-8",
    ).stdout.split()
    names = set()
    for path in listed:
        text = (ROOT / path).read_text(encoding="utf-8", errors="replace")
        names.update(re.findall(r"^class_name (\w+)", text, re.MULTILINE))
    cache_path = ROOT / ".godot/global_script_class_cache.cfg"
    cache = cache_path.read_text(encoding="utf-8", errors="replace") if cache_path.exists() else ""
    missing = [name for name in sorted(names) if f'"class": &"{name}"' not in cache]
    if missing:
        print(f"class_name の登録を更新します({len(missing)}件: {' '.join(missing)})", flush=True)
        subprocess.run([str(GODOT), "--headless", "--path", ".", "--import"], cwd=ROOT,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


# Godotはスクリプトのエラーがあっても終了コード0で終わるため、ログを見て SCRIPT ERROR があれば失敗にする。
def run_godot(command: list) -> None:
    print("$", " ".join(str(part) for part in command), flush=True)
    USER_DIR.mkdir(parents=True, exist_ok=True)
    proc = subprocess.Popen([str(part) for part in command], cwd=ROOT, stdout=subprocess.PIPE,
                            stderr=subprocess.STDOUT, text=True, encoding="utf-8", errors="replace",
                            env={**os.environ, "APPDATA": str(USER_DIR)})
    lines = []
    for line in proc.stdout:
        print(line, end="", flush=True)
        lines.append(line.rstrip())
    proc.wait()
    errors = ["\n  ".join(lines[i:i + 2]) for i, line in enumerate(lines) if "SCRIPT ERROR" in line]
    if errors or proc.returncode != 0:
        print("撮影でスクリプトのエラーが出たため、結合せずに止めます:", *errors[:10], sep="\n", flush=True)
        raise subprocess.CalledProcessError(proc.returncode or 1, command)


def main() -> None:
    if len(sys.argv) < 3 or sys.argv[1] not in [*SCENES, *FORGE_BOOKS, "recheck-endless"]:
        sys.exit(__doc__)
    kind, target = sys.argv[1], sys.argv[2]
    ensure_class_cache()
    if kind == "recheck-endless":
        recheck(FORGE_BOOKS["forge-endless"])
        return
    if kind in FORGE_BOOKS:
        forge(int(target), FORGE_BOOKS[kind])
        return
    if target != "all":
        try:
            make(kind, target)
        except subprocess.CalledProcessError:
            sys.exit(1)
        return
    failed = []
    for name in targets(kind):
        if (OUT_DIR / f"{kind}_{name}.mp4").exists():
            continue
        try:
            make(kind, name)
        except subprocess.CalledProcessError:
            failed.append(name)
    print("失敗:", " ".join(failed) if failed else "なし")


def engine_ready() -> bool:
    try:
        with urllib.request.urlopen(ENGINE_URL, timeout=2):
            return True
    except OSError:
        return False


# 読み上げの前にエンジンが応答するかを見て、止まっていれば起動する(撮影が終わっても動かしたまま残る)。
def ensure_engine() -> None:
    if engine_ready():
        return
    if not VOICEVOX_ENGINE.exists():
        sys.exit(f"VOICEVOXエンジンが見つかりません: {VOICEVOX_ENGINE}")
    print("VOICEVOXエンジンを起動しています…", flush=True)
    subprocess.Popen([str(VOICEVOX_ENGINE), "--host", "127.0.0.1", "--port", "50021"],
                     creationflags=getattr(subprocess, "CREATE_NEW_CONSOLE", 0))
    deadline = time.time() + ENGINE_BOOT_SECONDS
    while time.time() < deadline:
        if engine_ready():
            return
        time.sleep(2)
    sys.exit("VOICEVOXエンジンが起動しませんでした")


def make(kind: str, target: str) -> None:
    ensure_engine()
    work = WORK_DIR / f"{kind}_{target}"
    shutil.rmtree(work, ignore_errors=True)
    frames = work / "f"
    frames.mkdir(parents=True)
    narration = NARRATIONS[kind](target)
    narration_path = work / "narration.json"
    narration_path.write_text(json.dumps(narration, ensure_ascii=False), encoding="utf-8")

    run([sys.executable, "tools/pv_voice.py", work / "voice", narration_path])
    audio = work / "audio.avi"
    run_godot([
        GODOT, "--path", ".", "--write-movie", audio, "--fixed-fps", FPS, SCENES[kind], "--",
        f"--narration={narration_path}", f"--voice={work / 'voice'}", f"--frames={frames}",
    ])
    start = int((frames / "start.txt").read_text().strip())
    seconds = len(list(frames.glob("*.jpg"))) / FPS
    video_kbps = int(MAX_MEGABYTES * 8000 / seconds) - AUDIO_KBPS
    out = OUT_DIR / f"{kind}_{target}.mp4"
    volume = ["-af", louder(narration["gain_db"])] if "gain_db" in narration else []
    run([
        FFMPEG, "-y", "-loglevel", "error",
        "-framerate", FPS, "-start_number", start, "-i", frames / "%05d.jpg",
        "-ss", f"{start / FPS:.4f}", "-i", audio,
        "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", "18",
        "-maxrate", f"{video_kbps}k", "-bufsize", f"{video_kbps}k",
        *volume, "-c:a", "aac", "-b:a", f"{AUDIO_KBPS}k", "-shortest", out,
    ])
    shutil.rmtree(work, ignore_errors=True)
    print(f"書き出し: {out}")


if __name__ == "__main__":
    main()
