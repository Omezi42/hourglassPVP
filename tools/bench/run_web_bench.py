#!/usr/bin/env python3
"""Web版の対局画面の速さを、手元のChromeで測る(Architecture.md 10.24節)。

    python tools/bench/run_web_bench.py --export        # 書き出してから横と縦を1回ずつ
    python tools/bench/run_web_bench.py 720x1280 --slow 4   # 書き出し済みのものを、CPUを1/4にして縦で

結果はコマの間隔(ms)。`idle` 止まっているとき / `act` 演出中 / `idle2` 演出の後。
"""

import argparse
import asyncio
import http.server
import json
import subprocess
import tempfile
import threading
import time
import urllib.request
from pathlib import Path

import websockets

ROOT = Path(__file__).resolve().parents[2]
OUT = ROOT / "build" / "web_bench"
GODOT = "C:/Users/omezi/Documents/Godot_v4.6.2-stable_win64_console.exe"
CHROME = "C:/Program Files/Google/Chrome/Application/chrome.exe"
PORT = 8099
DEBUG_PORT = 9333
TIMEOUT_SECONDS = 150

results: list = []


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(OUT), **kwargs)

    def do_POST(self):
        results.append(self.rfile.read(int(self.headers["Content-Length"])).decode())
        self.send_response(204)
        self.end_headers()

    def log_message(self, *_args):
        pass


def export() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    subprocess.run(["python", "tools/ensure_export_filters.py", "export_presets.cfg"], cwd=ROOT, check=True)
    log = ROOT / "logs" / "export_web_bench.log"
    with open(log, "w", encoding="utf8") as out:
        subprocess.run(
            [GODOT, "--headless", "--path", ".", "--export-release", "WebBench", str(OUT / "index.html")],
            cwd=ROOT, stdout=out, stderr=subprocess.STDOUT, check=True, timeout=600,
        )


async def measure(size: str, slow: float) -> None:
    page = None
    for _ in range(60):
        try:
            tabs = json.load(urllib.request.urlopen(f"http://127.0.0.1:{DEBUG_PORT}/json"))
            page = next(t for t in tabs if t["type"] == "page")
            break
        except (OSError, StopIteration):
            await asyncio.sleep(0.5)
    logs: list = []
    async with websockets.connect(page["webSocketDebuggerUrl"], max_size=None) as socket:
        count = 0

        async def command(method: str, **params):
            nonlocal count
            count += 1
            mine = count
            await socket.send(json.dumps({"id": mine, "method": method, "params": params}))
            while True:
                reply = json.loads(await socket.recv())
                if reply.get("id") == mine:
                    return reply
                if reply.get("method") == "Runtime.consoleAPICalled":
                    logs.append(" ".join(str(a.get("value", "")) for a in reply["params"]["args"])[:300])

        await command("Runtime.enable")
        await command("Page.enable")
        width, height = (int(v) for v in size.split("x"))
        await command("Emulation.setDeviceMetricsOverride", width=width, height=height, deviceScaleFactor=1, mobile=False)
        if slow > 1:
            await command("Emulation.setCPUThrottlingRate", rate=slow)
        before = len(results)
        started = time.time()
        await command("Page.navigate", url=f"http://127.0.0.1:{PORT}/index.html")
        while len(results) == before and time.time() - started < TIMEOUT_SECONDS:
            await asyncio.sleep(1)
            await command("Runtime.evaluate", expression="1")
        if len(results) == before:
            print("TIMEOUT", size, logs[-6:])
        else:
            print(json.dumps({"size": size, "slow": slow, **json.loads(results[-1])}, ensure_ascii=False), flush=True)
        for line in [entry for entry in logs if "ERROR" in entry][:4]:
            print("LOG", line)


def run(size: str, slow: float) -> None:
    with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as profile:
        chrome = subprocess.Popen(
            [CHROME, "--headless=new", f"--remote-debugging-port={DEBUG_PORT}", f"--user-data-dir={profile}",
             "--no-first-run", "--no-default-browser-check", "--disable-gpu-vsync", "--disable-frame-rate-limit",
             "--autoplay-policy=no-user-gesture-required", "--window-size=1300,1300",
             # 本物のサーバーへつなぎに行かせない
             "--host-resolver-rules=MAP * ~NOTFOUND , EXCLUDE 127.0.0.1", "about:blank"],
            stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        )
        try:
            asyncio.run(measure(size, slow))
        finally:
            subprocess.run(["taskkill", "/PID", str(chrome.pid), "/T", "/F"], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            time.sleep(1)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("sizes", nargs="*", default=["1280x720", "720x1280"])
    parser.add_argument("--export", action="store_true")
    parser.add_argument("--slow", type=float, default=1.0)
    args = parser.parse_args()
    if args.export:
        export()
    server = http.server.ThreadingHTTPServer(("127.0.0.1", PORT), Handler)
    threading.Thread(target=server.serve_forever, daemon=True).start()
    for size in args.sizes:
        run(size, args.slow)


if __name__ == "__main__":
    main()
