"""固有演出の判定画面のローカルサーバー。

使い方:
    python tools/fx_review/server.py        # http://127.0.0.1:8791/ を開く

動画は shoot.py が tools/fx_review/out/ へ書き出す(git には入れない)。
判定とひとことは tools/fx_review/verdicts.json に残る。演出のスクリプトを直すと、その演出は「見直し」へ戻る。
"""

import json
import os
import re
import threading
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

import clips

PORT = int(os.environ.get("PORT", "8791"))
INDEX = clips.HERE / "index.html"
FONT = clips.ROOT / "assets" / "fonts" / "ZenKakuGothicNew-Bold.ttf"
CHUNK = 256 * 1024
_lock = threading.Lock()


def _spec_lines() -> dict:
    """仕様書(GameDesign.md 9章)の表。カード名 → その演出の説明。"""
    rows = re.findall(r"^\| \*\*(.+?)\*\* \| (.+?) \|$", clips.SPEC.read_text(encoding="utf-8"), re.M)
    return dict(rows)


def _verdicts() -> dict:
    return json.loads(clips.VERDICTS.read_text(encoding="utf-8")) if clips.VERDICTS.exists() else {}


def _state(now: str, shot: bool, verdict: dict) -> str:
    if not shot:
        return "filming"
    if not verdict:
        return "wait"
    if verdict["source"] != now:
        return "again"
    return verdict["verdict"]


def _items() -> list[dict]:
    cards = {c["id"]: c for c in json.loads(clips.CARD_TEXTS.read_text(encoding="utf-8"))["cards"]}
    spec, verdicts, found = _spec_lines(), _verdicts(), []
    for item in clips.items():
        card = cards.get(clips.card_id(item))
        if card is None:
            continue
        now, known = clips.source_hash(item), clips.notes(item)
        takes = {
            take: known[take]
            for take in clips.TAKES
            if take in known and clips.clip_path(item, take).exists()
        }
        shot = takes.get("own", {}).get("source") == now
        verdict = verdicts.get(item, {})
        found.append({
            "item": item,
            "name": card["display_name"],
            "when": "登場" if item.endswith("_entrance") else "効果",
            "cost": card["cost"],
            "order": card["pool_index"],
            "text": card["full_text"],
            "spec": spec.get(card["display_name"], ""),
            "takes": takes,
            "state": _state(now, shot, verdict),
            "note": verdict.get("note", ""),
        })
    return sorted(found, key=lambda e: (e["order"], e["item"]))


def _judge(entries: list[dict]) -> None:
    with _lock:
        verdicts = _verdicts()
        for entry in entries:
            item = entry["item"]
            if item not in clips.items():
                raise ValueError(f"知らない演出: {item}")
            if entry["verdict"] is None:
                verdicts.pop(item, None)
                continue
            if entry["verdict"] not in ("ok", "fix"):
                raise ValueError(f"知らない判定: {entry['verdict']}")
            verdicts[item] = {
                "verdict": entry["verdict"],
                "note": str(entry.get("note", "")).strip(),
                "source": clips.source_hash(item),
                "on": time.strftime("%Y-%m-%d"),
            }
        clips.write_json(clips.VERDICTS, verdicts)


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, fmt, *args):
        pass

    def _send(self, status: int, body, content_type="application/json; charset=utf-8") -> None:
        data = body if isinstance(body, bytes) else json.dumps(body, ensure_ascii=False).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(data)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(data)

    def _send_clip(self, path: Path) -> None:
        """動画を求められた範囲だけ返す(範囲で返さないと、ブラウザがコマ送り・巻き戻しをできない)。"""
        size = path.stat().st_size
        asked = re.fullmatch(r"bytes=(\d*)-(\d*)", self.headers.get("Range", ""))
        first, last = 0, size - 1
        if asked and asked.group(1):
            first = int(asked.group(1))
            last = min(int(asked.group(2) or last), last)
        elif asked and asked.group(2):
            first = max(size - int(asked.group(2)), 0)
        if first > last:
            self.send_response(416)
            self.send_header("Content-Range", f"bytes */{size}")
            self.send_header("Content-Length", "0")
            self.end_headers()
            return
        self.send_response(206 if asked else 200)
        self.send_header("Content-Type", "video/mp4")
        self.send_header("Accept-Ranges", "bytes")
        self.send_header("Content-Length", str(last - first + 1))
        if asked:
            self.send_header("Content-Range", f"bytes {first}-{last}/{size}")
        self.end_headers()
        with path.open("rb") as clip:
            clip.seek(first)
            left = last - first + 1
            while left > 0:
                part = clip.read(min(CHUNK, left))
                if not part:
                    break
                self.wfile.write(part)
                left -= len(part)

    def do_GET(self):
        path = self.path.split("?")[0]
        try:
            clip = re.fullmatch(r"/clip/([a-z0-9_]+)/([a-z_]+)\.mp4", path)
            if clip and clips.clip_path(*clip.groups()).exists():
                self._send_clip(clips.clip_path(*clip.groups()))
            elif path in ("/", "/index.html"):
                self._send(200, INDEX.read_bytes(), "text/html; charset=utf-8")
            elif path == "/font.ttf":
                self._send(200, FONT.read_bytes(), "font/ttf")
            elif path == "/api/items":
                self._send(200, {"items": _items()})
            else:
                self._send(404, {"error": "not found"})
        except (ConnectionAbortedError, ConnectionResetError, BrokenPipeError):
            pass  # 動画の読み込みを途中でやめた(ページを送った)。
        except Exception as e:  # noqa: BLE001 ローカル専用ツールのため、原因をそのまま画面へ返す
            self._send(500, {"error": str(e)})

    def do_POST(self):
        try:
            body = json.loads(self.rfile.read(int(self.headers.get("Content-Length", "0"))) or b"{}")
            if self.path != "/api/judge":
                self._send(404, {"error": "not found"})
                return
            _judge(body["entries"])
            self._send(200, {"saved": len(body["entries"])})
        except Exception as e:  # noqa: BLE001
            self._send(400, {"error": str(e)})


def main() -> None:
    print(f"固有演出の判定画面: http://127.0.0.1:{PORT}/")
    ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()


if __name__ == "__main__":
    main()
