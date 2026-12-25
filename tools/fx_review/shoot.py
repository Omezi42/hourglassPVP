"""固有演出を録って、1本ずつの動画に切り出す(判定は server.py の画面で行う)。

使い方:
    python tools/fx_review/shoot.py                       # 動画が無いか、演出のスクリプト・専用の音より古いもの
    python tools/fx_review/shoot.py hammer_effect dash_entrance --takes own,foe
    python tools/fx_review/shoot.py --force               # 部品(SandBrush など)だけを直したとき

録り方(--takes): own 自分 / foe 相手 / again 同じ対局の2回目(短縮版) / own_portrait・foe_portrait 縦画面
"""

import argparse
import json
import os
import shutil
import subprocess
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from pathlib import Path

import clips

GODOT = os.environ.get("GODOT", r"C:\Users\omezi\Documents\Godot_v4.6.2-stable_win64_console.exe")
FPS = 60
# 1回の起動で録る本数。多すぎると途中で落ちたときの録り直しと、一時ファイルが大きくなる。
BATCH = 24
# Godot を同時に動かす本数(ほかの作業の検査と重なるため、2本まで)。
AT_ONCE = 2
SECONDS_PER_SHOT = 60
# 演出の前後に残すコマ数。前は出す所が見えるように、後ろは結果が落ち着くまで。
BEFORE_FRAMES = 40
AFTER_FRAMES = 48
DEFAULT_TAKES = "own,foe,again"


def record(batch: list[tuple[str, str]], portrait: bool, work: Path) -> list[dict]:
    """1回の起動で続けて録り、演出の出たコマの控えを返す。"""
    movie, info = work / "movie.avi", work / "shots.json"
    env = dict(os.environ, APPDATA=str(work / "appdata"))  # 実データ(user://)に触らせない
    (work / "appdata").mkdir()
    asked = [f"{item}:{take.removesuffix(clips.PORTRAIT)}" for item, take in batch]
    log = work / "log.txt"
    with log.open("w", encoding="utf-8") as out:
        try:
            subprocess.run(
                [GODOT, "--path", str(clips.ROOT), "--write-movie", str(movie),
                 "--fixed-fps", str(FPS), "res://tools/fx_review/record.tscn", "--",
                 str(info), "portrait" if portrait else "landscape", *asked],
                stdout=out, stderr=subprocess.STDOUT, env=env, timeout=120 + SECONDS_PER_SHOT * len(batch),
            )
        except subprocess.TimeoutExpired:
            print("  時間切れ:", asked)
    lines = log.read_text(encoding="utf-8", errors="replace").splitlines()
    wrong = [f"{line.strip()} {after.strip()}" for line, after in zip(lines, lines[1:]) if "SCRIPT ERROR" in line]
    for text in dict.fromkeys(wrong):
        print("  ", text)
    return json.loads(info.read_text(encoding="utf-8")) if info.exists() else []


def cut(movie: Path, shot: dict, item: str, take: str) -> None:
    start = max(shot["start"], shot["first"] - BEFORE_FRAMES)
    end = min(shot["end"], shot["last"] + AFTER_FRAMES)
    path = clips.clip_path(item, take)
    path.parent.mkdir(parents=True, exist_ok=True)
    spare = path.with_suffix(".tmp.mp4")
    # 縦画面は時計回りに倒して録ってある(`record.gd` の `_lying_frame()`)。
    upright = ["-vf", "transpose=2"] if take.endswith(clips.PORTRAIT) else []
    subprocess.run(
        ["ffmpeg", "-v", "error", "-y", "-ss", f"{start / FPS:.4f}", "-t", f"{(end - start) / FPS:.4f}",
         "-i", str(movie), *upright, "-c:v", "libx264", "-crf", "24", "-preset", "veryfast", "-g", "10",
         "-pix_fmt", "yuv420p", "-c:a", "aac", "-b:a", "128k", "-movflags", "+faststart", str(spare)],
        check=True,
    )
    spare.replace(path)
    known = clips.notes(item)
    known[take] = {
        "source": clips.source_hash(item),
        "sound": clips.sound_hash(item),
        "from": round((shot["first"] - start) / FPS, 3),
        "to": round((shot["last"] - start) / FPS, 3),
        "at": int(time.time()),
    }
    clips.write_json(path.parent / "clips.json", known)


def shoot(batch: list[tuple[str, str]]) -> list[str]:
    portrait = batch[0][1].endswith(clips.PORTRAIT)
    work = Path(tempfile.mkdtemp(prefix="fx_review_"))
    missed = []
    try:
        shots = record(batch, portrait, work)
        for index, (item, take) in enumerate(batch):
            if index >= len(shots) or shots[index].get("missed"):
                missed.append(f"{item}:{take}")
                continue
            cut(work / "movie.avi", shots[index], item, take)
    finally:
        shutil.rmtree(work, ignore_errors=True)
    print(f"  {batch[0][0]} から {len(batch)} 本: 録れなかった {missed or 'なし'}", flush=True)
    return missed


def wanted(args) -> list[tuple[str, str]]:
    found = []
    for item in args.items or clips.items():
        known, now, sound = clips.notes(item), clips.source_hash(item), clips.sound_hash(item)
        for take in args.takes.split(","):
            old = known.get(take, {})
            fresh = old.get("source") == now and clips.clip_path(item, take).exists()
            if take in clips.SOUND_TAKES and sound:
                fresh = fresh and old.get("sound") == sound
            if args.force or not fresh:
                found.append((item, take))
    return found


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("items", nargs="*")
    parser.add_argument("--takes", default=DEFAULT_TAKES)
    parser.add_argument("--force", action="store_true", help="新しい動画があっても録り直す")
    parser.add_argument("--jobs", type=int, default=AT_ONCE, help="Godot を同時に動かす本数")
    args = parser.parse_args()
    jobs = wanted(args)
    # 縦と横は画面の組み方が違うので、同じ起動に混ぜない。
    batches = []
    for portrait in (False, True):
        same = [job for job in jobs if job[1].endswith(clips.PORTRAIT) == portrait]
        batches += [same[i:i + BATCH] for i in range(0, len(same), BATCH)]
    print(f"{len(jobs)} 本を {len(batches)} 回に分けて録る", flush=True)
    with ThreadPoolExecutor(args.jobs) as pool:
        missed = [name for part in pool.map(shoot, batches) for name in part]
    print("録れなかった:", " ".join(missed) if missed else "なし")


if __name__ == "__main__":
    main()
