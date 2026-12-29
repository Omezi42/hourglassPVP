"""build/wiki/ を手元で配る。Cloudflare Pages と同じく、`/c/sand` のような拡張子の無いURLで .html を返し、無いページはトップを返す。"""

import socket
import sys
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "build" / "wiki"


class Server(ThreadingHTTPServer):
    # ブラウザは localhost を先に ::1 で引く。IPv4 だけで待つと、つなぐたびに待たされる
    address_family = socket.AF_INET6
    # 1ページで数十本を同時に取りに来る。既定の5本では待ち行列からあふれる
    request_queue_size = 128


class Handler(SimpleHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def translate_path(self, path):
        full = Path(super().translate_path(path))
        if full.is_file() or full == ROOT:
            return str(full)
        if full.with_name(full.name + ".html").is_file():
            return str(full.with_name(full.name + ".html"))
        return str(full if full.suffix else ROOT / "index.html")

    def end_headers(self):
        self.send_header("Cache-Control", "no-store")
        super().end_headers()

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    Server(("::1", int(sys.argv[1])), partial(Handler, directory=str(ROOT))).serve_forever()
