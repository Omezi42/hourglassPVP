"""itch.io・PLiCy・アプリ版(PWA)向けの起動部と、Cloudflare Pages へ上げる pck 一式を作る(Architecture.md 4.6節)。

使い方: python tools/make_portal.py <build/web> <build_id> <engine_version>
出力:   build/portal/ と build/portal.zip(起動部・pck を含まない)
        build/app/    (アプリ版。GitHub Pages の sunadokei-arena-app へ上げる起動部)
        build/pages/(index-{build_id}.pck・latest.json・builds.json・_headers)
        過去の版の pck は tools/sync_pck_archive.py がデプロイの前に足す。
アイコン(tools/app/icon-*.png と、ゲーム本体の icon.png)は tools/discord/build_server_icon.py が書き出したものを置いてある。
"""

import json
import os
import shutil
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
APP_SRC = ROOT / "tools" / "app"
PAGES_ORIGIN = os.environ.get("PORTAL_PAGES_ORIGIN", "https://sunadokei-arena.pages.dev/")
# リプレイの記録を postMessage で渡してよい親ページ(攻略サイト。Architecture.md 10.21節)。
WIKI_HOST = "sunadokei-arena-wiki.pages.dev"
PORTAL_EXCLUDE = {"index.pck", "index.html"}
APP_ICONS = ("icon-192.png", "icon-512.png")

HEADERS = """/latest.json
  Access-Control-Allow-Origin: *
  Cache-Control: no-store

/builds.json
  Access-Control-Allow-Origin: *
  Cache-Control: no-store

/*.pck
  Access-Control-Allow-Origin: *
  Cache-Control: public, max-age=31536000, immutable
"""

LOADER = """
window.hourglassPortal = true;
const PORTAL_ORIGIN = %(origin)s;
const PORTAL_ENGINE = %(engine)s;
const PORTAL_MSG_FAILED = %(failed)s;
const PORTAL_MSG_OUTDATED = %(outdated)s;
function portalLatest() {
	return fetch(PORTAL_ORIGIN + 'latest.json', { cache: 'no-store' })
		.then((r) => (r.ok ? r.json() : Promise.reject(new Error())))
		.catch(() => Promise.reject(new Error(PORTAL_MSG_FAILED)))
		.then((latest) => (latest.engine === PORTAL_ENGINE ? latest : Promise.reject(new Error(PORTAL_MSG_OUTDATED))));
}
// 攻略サイトからの再生(?replay=1&build={版})。その版の pck を読み、記録が届くのを待ってから起動する。
const PORTAL_PARAMS = new URLSearchParams(window.location.search);
const PORTAL_WIKI_HOST = %(wiki)s;
const PORTAL_MSG_NO_BUILD = %(no_build)s;
function portalWikiOrigin(origin) {
	const host = new URL(origin).hostname;
	return host === PORTAL_WIKI_HOST || host.endsWith('.' + PORTAL_WIKI_HOST) || host === 'localhost' || host === '127.0.0.1';
}
function portalReplayRecord() {
	return new Promise((resolve) => {
		window.addEventListener('message', (event) => {
			if (!portalWikiOrigin(event.origin) || !event.data || event.data.type !== 'hourglass-replay') return;
			window.hourglassReplay = JSON.stringify(event.data.record);
			resolve();
		});
		if (window.parent !== window) window.parent.postMessage({ type: 'hourglass-replay-ready' }, '*');
	});
}
function portalReplayPack() {
	const build = PORTAL_PARAMS.get('build') || '';
	const pack = fetch(PORTAL_ORIGIN + 'builds.json', { cache: 'no-store' })
		.then((r) => (r.ok ? r.json() : Promise.reject(new Error())))
		.catch(() => Promise.reject(new Error(PORTAL_MSG_FAILED)))
		.then((list) => (list.engine === PORTAL_ENGINE && list.builds[build] ? list.builds[build] : Promise.reject(new Error(PORTAL_MSG_NO_BUILD))));
	return Promise.all([pack, portalReplayRecord()]).then(([entry]) => entry);
}
function portalPack() {
	return PORTAL_PARAMS.has('replay') ? portalReplayPack() : portalLatest();
}
%(extra)s"""

PORTAL_MESSAGES = {
    "failed": "ゲームを読み込めませんでした。\nページを再読み込みしてください。",
    "outdated": "このページの版が古くなっています。\nunityroom版で遊んでください。\nhttps://unityroom.com/games/sunadokei_arena",
}
APP_MESSAGES = {
    "failed": "通信できません。\n通信できる場所で、開き直してください。",
    "outdated": "アプリを開き直してください。",
}
NO_BUILD_MESSAGE = "この版の対局は再生できません。"
# 砂丘の夜空の色(砂時計「サンド」の sky_top)。project.godot の boot_splash/bg_color と、tools/app/ の manifest・offline.html も同じ色にする。
NIGHT = "#2b0620"
BODY_OLD = "background-color: black;"
BODY_NEW = f"background-color: {NIGHT};"
# 読み込みの棒。砂の色(サンドの sand_hi・sand_mid・sand_low)がたまっていく。
SAND = "linear-gradient(#ffd69f, #f0b765 45%, #d99142)"
BAR_STYLE = f"""
#status-progress {{
	appearance: none;
	width: min(50%, 360px);
	height: 8px;
	border: 0;
	border-radius: 4px;
	overflow: hidden;
	background: #1a0312;
	box-shadow: inset 0 1px 2px rgba(0, 0, 0, 0.6), 0 1px 0 rgba(248, 242, 235, 0.12);
}}

#status-progress::-webkit-progress-bar {{
	background: transparent;
}}

#status-progress::-webkit-progress-value {{
	background: {SAND};
	border-radius: 4px;
}}

#status-progress::-moz-progress-bar {{
	background: {SAND};
	border-radius: 4px;
}}
		</style>"""
# Godot が書き出す絵は名前が変わらず、アプリ版の sw.js が古いものを返し続けるので、番号を付けたものを指す。
APP_ICON = 'href="icon-192.png?v=2"'
APP_SWAPS = (
    ('href="index.icon.png"', APP_ICON),
    ('href="index.apple-touch-icon.png"', APP_ICON),
    ('src="index.png"', 'src="index.png?v=2"'),
)
APP_EXTRA = "if ('serviceWorker' in navigator) navigator.serviceWorker.register('sw.js');\n"
APP_HEAD = f"""<link rel="manifest" href="manifest.webmanifest">
<meta name="apple-mobile-web-app-capable" content="yes">
<meta name="theme-color" content="{NIGHT}">
</head>"""

START_OLD = "\t\tengine.startGame({\n"
START_NEW = """\t\tportalPack().then((latest) => engine.startGame({
\t\t\t'mainPack': PORTAL_ORIGIN + latest.pck,
\t\t\t'fileSizes': Object.assign({}, GODOT_CONFIG['fileSizes'], { [PORTAL_ORIGIN + latest.pck]: latest.size }),
"""
THEN_OLD = "\t\t}).then(() => {\n\t\t\tsetStatusMode('hidden');"
THEN_NEW = "\t\t})).then(() => {\n\t\t\tsetStatusMode('hidden');"
CONFIG_ANCHOR = "const GODOT_CONFIG = "


def replace_once(text: str, old: str, new: str) -> str:
    if text.count(old) != 1:
        sys.exit(f"make_portal: index.html の想定箇所が見つからない: {old[:40]!r}")
    return text.replace(old, new)


def make_loader(html: str, engine: str, messages: dict, extra: str = "") -> str:
    loader = LOADER % {
        "origin": json.dumps(PAGES_ORIGIN),
        "engine": json.dumps(engine),
        "failed": json.dumps(messages["failed"], ensure_ascii=False),
        "outdated": json.dumps(messages["outdated"], ensure_ascii=False),
        "wiki": json.dumps(WIKI_HOST),
        "no_build": json.dumps(NO_BUILD_MESSAGE, ensure_ascii=False),
        "extra": extra,
    }
    html = replace_once(html, BODY_OLD, BODY_NEW)
    html = replace_once(html, "</style>", BAR_STYLE.lstrip("\n"))
    html = replace_once(html, CONFIG_ANCHOR, loader + CONFIG_ANCHOR)
    html = replace_once(html, START_OLD, START_NEW)
    return replace_once(html, THEN_OLD, THEN_NEW)


def copy_engine_files(web: Path, out: Path) -> None:
    for f in web.iterdir():
        if f.is_file() and f.name not in PORTAL_EXCLUDE:
            shutil.copy2(f, out / f.name)


def make_portal(web: Path, root: Path, engine: str) -> None:
    portal = root / "portal"
    shutil.rmtree(portal, ignore_errors=True)
    portal.mkdir(parents=True)
    copy_engine_files(web, portal)
    html = (web / "index.html").read_text(encoding="utf-8")
    (portal / "index.html").write_text(make_loader(html, engine, PORTAL_MESSAGES), encoding="utf-8", newline="\n")
    shutil.make_archive(str(root / "portal"), "zip", portal)


def make_app(web: Path, root: Path, engine: str) -> None:
    app = root / "app"
    shutil.rmtree(app, ignore_errors=True)
    app.mkdir(parents=True)
    copy_engine_files(web, app)
    html = (web / "index.html").read_text(encoding="utf-8")
    html = make_loader(html, engine, APP_MESSAGES, APP_EXTRA)
    html = replace_once(html, "</head>", APP_HEAD)
    for old, new in APP_SWAPS:
        html = replace_once(html, old, new)
    (app / "index.html").write_text(html, encoding="utf-8", newline="\n")
    shutil.copy2(APP_SRC / "manifest.webmanifest", app / "manifest.webmanifest")
    shutil.copy2(APP_SRC / "offline.html", app / "offline.html")
    for icon in APP_ICONS:
        shutil.copy2(APP_SRC / icon, app / icon)
    sw = (APP_SRC / "sw.js").read_text(encoding="utf-8").replace("__ENGINE__", json.dumps(engine))
    (app / "sw.js").write_text(sw, encoding="utf-8", newline="\n")


def make_pages(web: Path, root: Path, build_id: str, engine: str) -> None:
    pages = root / "pages"
    shutil.rmtree(pages, ignore_errors=True)
    pages.mkdir(parents=True)
    pck_name = f"index-{build_id}.pck"
    shutil.copy2(web / "index.pck", pages / pck_name)
    latest = {"build": build_id, "pck": pck_name, "size": (web / "index.pck").stat().st_size, "engine": engine}
    (pages / "latest.json").write_text(json.dumps(latest), encoding="utf-8")
    builds = {"engine": engine, "builds": {build_id: {"pck": pck_name, "size": latest["size"]}}}
    (pages / "builds.json").write_text(json.dumps(builds), encoding="utf-8")
    (pages / "_headers").write_text(HEADERS, encoding="utf-8", newline="\n")
    print(f"portal: {root / 'portal.zip'} / app: {root / 'app'} / pages: {pck_name}")


def main() -> None:
    web, build_id, engine = Path(sys.argv[1]), sys.argv[2], sys.argv[3]
    root = web.parent
    make_portal(web, root, engine)
    make_app(web, root, engine)
    make_pages(web, root, build_id, engine)


if __name__ == "__main__":
    main()
