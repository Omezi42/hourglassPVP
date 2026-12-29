#!/usr/bin/env python3
"""紹介PVを1本、読み上げから動画まで通しで作る(Architecture.md 10.20節)。

    python tools/make_pv.py wide   # 横 1920x1080。曲と効果音だけ
    python tools/make_pv.py tall   # 縦 1080x1920。ずんだもんが読み上げる

台本は tools/pv_narration.json。tools/shorts/out/pv_<向き>.mp4 へ出す。
撮影中はGodotのウィンドウが開く。閉じない。同時に2本走らせない。
"""

import shutil
import subprocess
import sys

from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent / "shorts"))
import make_short as short  # noqa: E402

SCENES = {"wide": "res://tools/record_pv.tscn", "tall": "res://tools/record_pv_vertical.tscn"}
SPOKEN = ["tall"]
CRF = 16
# ゲームの音量のままでは動画として小さいため持ち上げる(dB)。はみ出す山は頭打ちにする。
GAIN_DB = {"wide": 6, "tall": 4}
PEAK = 0.84


def main() -> None:
    if len(sys.argv) != 2 or sys.argv[1] not in SCENES:
        sys.exit(__doc__)
    kind = sys.argv[1]
    short.ensure_class_cache()
    work = short.WORK_DIR / f"pv_{kind}"
    shutil.rmtree(work, ignore_errors=True)
    frames = work / "f"
    frames.mkdir(parents=True)
    options = [f"--frames={frames}"]
    if kind in SPOKEN:
        short.ensure_engine()
        short.run([sys.executable, "tools/pv_voice.py", work / "voice"])
        options.append(f"--voice={work / 'voice'}")
    audio = work / "audio.avi"
    try:
        short.run_godot([
            short.GODOT, "--path", ".", "--write-movie", audio, "--fixed-fps", short.FPS, SCENES[kind], "--", *options,
        ])
    except subprocess.CalledProcessError:
        sys.exit(1)
    start = int((frames / "start.txt").read_text().strip())
    out = short.OUT_DIR / f"pv_{kind}.mp4"
    short.run([
        short.FFMPEG, "-y", "-loglevel", "error",
        "-framerate", short.FPS, "-start_number", start, "-i", frames / "%05d.jpg",
        "-ss", f"{start / short.FPS:.4f}", "-i", audio,
        "-map", "0:v", "-map", "1:a", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-crf", CRF,
        "-af", f"volume={GAIN_DB[kind]}dB,alimiter=limit={PEAK}:level=disabled",
        "-c:a", "aac", "-b:a", f"{short.AUDIO_KBPS}k", "-shortest", "-movflags", "+faststart", out,
    ])
    shutil.rmtree(work, ignore_errors=True)
    print(f"書き出し: {out}")


if __name__ == "__main__":
    main()
