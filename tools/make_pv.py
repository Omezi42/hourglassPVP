#!/usr/bin/env python3
"""指で対局画面を動かす動画を1本、読み上げから動画まで通しで作る(Architecture.md 10.20節)。

    python tools/make_pv.py wide       # 紹介PVの横 1920x1080。曲と効果音だけ
    python tools/make_pv.py tall       # 紹介PVの縦 1080x1920。ずんだもんが読み上げる
    python tools/make_pv.py tall_b     # 縦の、盤面と問いから始める案
    python tools/make_pv.py sample_a   # ショートの見本(sample_a / sample_b / sample_c)

tools/shorts/out/ へ、紹介PVは pv_<種類>.mp4、ショートの見本は <種類>.mp4 で出す。
撮影中はGodotのウィンドウが開く。閉じない。同時に2本走らせない。
"""

import shutil
import subprocess
import sys

from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "shorts"))
import make_short as short  # noqa: E402


# gain_db: ゲームの音量のままでは動画として小さいため持ち上げる量。はみ出す山は PEAK で頭打ちにする。
@dataclass
class Film:
    scene: str
    narration: str
    out: str
    gain_db: int = 4
    spoken: bool = True


SAMPLE_SCENE = "shorts/record_sample.tscn"
FILMS = {
    "wide": Film("record_pv.tscn", "pv_narration.json", "pv_wide", gain_db=6, spoken=False),
    "tall": Film("record_pv_vertical.tscn", "pv_narration.json", "pv_tall"),
    "tall_b": Film("record_pv_tall_b.tscn", "pv_narration_b.json", "pv_tall_b"),
    "sample_a": Film(SAMPLE_SCENE, "shorts/sample_a.json", "sample_a", gain_db=5),
    "sample_b": Film(SAMPLE_SCENE, "shorts/sample_b.json", "sample_b"),
    "sample_c": Film(SAMPLE_SCENE, "shorts/sample_c.json", "sample_c"),
}
CRF = 16
PEAK = 0.84


def main() -> None:
    if len(sys.argv) != 2 or sys.argv[1] not in FILMS:
        sys.exit(__doc__)
    film = FILMS[sys.argv[1]]
    short.ensure_class_cache()
    work = short.WORK_DIR / film.out
    shutil.rmtree(work, ignore_errors=True)
    frames = work / "f"
    frames.mkdir(parents=True)
    options = [f"--frames={frames}", f"--narration=res://tools/{film.narration}"]
    if film.spoken:
        short.ensure_engine()
        short.run([sys.executable, "tools/pv_voice.py", work / "voice", f"tools/{film.narration}"])
        options.append(f"--voice={work / 'voice'}")
    audio = work / "audio.avi"
    try:
        short.run_godot([
            short.GODOT, "--path", ".", "--write-movie", audio, "--fixed-fps", short.FPS,
            f"res://tools/{film.scene}", "--", *options,
        ])
    except subprocess.CalledProcessError:
        sys.exit(1)
    start = int((frames / "start.txt").read_text().strip())
    out = short.OUT_DIR / f"{film.out}.mp4"
    short.run([
        short.FFMPEG, "-y", "-loglevel", "error",
        "-framerate", short.FPS, "-start_number", start, "-i", frames / "%05d.jpg",
        "-ss", f"{start / short.FPS:.4f}", "-i", audio,
        "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", CRF,
        "-af", f"volume={film.gain_db}dB,alimiter=limit={PEAK}:level=disabled",
        "-c:a", "aac", "-b:a", f"{short.AUDIO_KBPS}k", "-shortest", "-movflags", "+faststart", out,
    ])
    shutil.rmtree(work, ignore_errors=True)
    print(f"書き出し: {out}")


if __name__ == "__main__":
    main()
