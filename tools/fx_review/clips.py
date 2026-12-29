"""固有演出の一覧と、録った動画の置き場所。`shoot.py` と `server.py` が読む。"""

import ast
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
SFX = ROOT / "assets" / "sfx"
SOUND_NOTES = ROOT / "tools" / "sfx_signatures.py"
PORTRAIT = "_portrait"
TAKES = ("own", "foe", "again", "own" + PORTRAIT, "foe" + PORTRAIT)
# 専用の音が鳴る録り方のうち、音を聴くのに使うもの。
SOUND_TAKES = ("own", "foe")


def items() -> list[str]:
    return sorted(p.stem for p in MOVES.glob("*.gd"))


def card_id(item: str) -> str:
    return re.sub(r"_(entrance|effect)$", "", item)


def source_hash(item: str) -> str:
    """演出のスクリプトの中身。直したら変わるので、前の判定と古い動画を見分けられる。"""
    text = (MOVES / f"{item}.gd").read_text(encoding="utf-8").replace("\r\n", "\n")
    return hashlib.sha1(text.encode("utf-8")).hexdigest()[:12]


def sound_name(item: str) -> str | None:
    """専用の音のファイル名。持たない演出は None。"""
    found = re.search(r"SoundBank\.Sfx\.(SIG_\w+)", (MOVES / f"{item}.gd").read_text(encoding="utf-8"))
    return found.group(1).lower() if found else None


def sound_hash(item: str) -> str | None:
    """専用の音の中身。作り直したら変わる。"""
    name = sound_name(item)
    return hashlib.sha1((SFX / f"{name}.wav").read_bytes()).hexdigest()[:12] if name else None


def sound_notes() -> dict:
    """専用の音 → 何が鳴るか(`sfx_signatures.py` の各音の説明)。"""
    tree = ast.parse(SOUND_NOTES.read_text(encoding="utf-8"))
    made = [f for f in tree.body if isinstance(f, ast.FunctionDef) and f.name.startswith("sig_")]
    return {f.name: ast.get_docstring(f) for f in made}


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
