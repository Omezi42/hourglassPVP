"""固有演出の一覧と、録った動画の置き場所。`shoot.py` と `server.py` が読む。"""

import hashlib
import json
import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[1]
OUT = HERE / "out"
VERDICTS = HERE / "verdicts.json"
MOVES = ROOT / "scripts" / "ui" / "signature" / "moves"
CARDS = ROOT / "data" / "cards"
CARD_TEXTS = ROOT / "functions" / "data" / "cards.json"
SPEC = ROOT / "docs" / "design" / "09_ui.md"
PORTRAIT = "_portrait"
TAKES = ("own", "foe", "again", "own" + PORTRAIT, "foe" + PORTRAIT)


def items() -> list[str]:
    return sorted(p.stem for p in MOVES.glob("*.gd"))


def card_id(item: str) -> str:
    return re.sub(r"_(entrance|effect)$", "", item)


def source_hash(item: str) -> str:
    """演出のスクリプトの中身。直したら変わるので、前の判定と古い動画を見分けられる。"""
    text = (MOVES / f"{item}.gd").read_text(encoding="utf-8").replace("\r\n", "\n")
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def clip_path(item: str, take: str) -> Path:
    return OUT / item / f"{take}.mp4"


def notes(item: str) -> dict:
    path = OUT / item / "clips.json"
    return json.loads(path.read_text(encoding="utf-8")) if path.exists() else {}


def write_json(path: Path, value) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    spare = path.with_suffix(".tmp")
    spare.write_text(
        json.dumps(value, ensure_ascii=False, indent=1, sort_keys=True) + "\n",
        encoding="utf-8", newline="\n",
    )
    spare.replace(path)
