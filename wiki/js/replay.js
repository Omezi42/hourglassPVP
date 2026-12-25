// リプレイ(GameDesign.md 32章 / Architecture.md 10.21節)。自分の対局(#replay/{match_id})と共有リンク(/r/{id})。
// 再生はゲーム本体(アプリ版の起動部)を iframe で開き、記録を postMessage で渡す。サイトで再生の仕組みを作り直さない。
import {currentUser, idToken} from "./auth.js";
import {paletteOf} from "./data.js";
import {drawScene} from "./engine.js";
import {allLetters, copyKey, esc, fold, html, narrow, onLeave} from "./dom.js";
import {UNREADABLE, notice, waitFor, when} from "./dunes.js";
import {authedBatchGet, authedDoc} from "./firestore.js";
import {KIND_LABELS} from "./mypage_stats.js";
import {layout, poseOf} from "./stage.js";

// Cloudflare Pages は1ファイル25MiBまでで wasm が載らないため、ゲームはアプリ版(GitHub Pages)の起動部で動かす。
const APP_URL = "https://omezi42.github.io/sunadokei-arena-app/";
const APP_ORIGIN = new URL(APP_URL).origin;
// 版ごとの pck の一覧(Architecture.md 4.6節)。
const BUILDS_URL = "https://sunadokei-arena.pages.dev/builds.json";
const SHARE_URL = "https://us-central1-hourglasspvp.cloudfunctions.net/wikiReplayShare";
const TITLE = "リプレイ", NOT_FOUND = "見つかりませんでした";
const DEFAULT_NAME = "ゲスト", DEFAULT_ICON = "sand", DEFAULT_TITLE = "novice";
const RESULT_LABELS = {win: "勝ち", lose: "負け", draw: "引き分け"};
// 画面の板。横長では、下の「共有リンクをコピー」まで1画面に入る大きさにする
const ASPECT = 9 / 16, WIDEST = 1168, SMALLEST = 720, ABOVE = 210, BELOW = 200, ABOVE_NARROW = 190, BELOW_NARROW = 250, AROUND = 330;

export const REPLAY_PATH = /^\/r\/([A-Za-z0-9]{10})$/;
export const REPLAY_HASH = /^replay\/([A-Za-z0-9_-]+)$/;

let buildsPromise = null;

function replayableBuilds() {
  if (!buildsPromise) {
    buildsPromise = fetch(BUILDS_URL, {cache: "no-store"})
      .then((response) => (response.ok ? response.json() : {builds: {}}))
      .catch(() => ({builds: {}}));
  }
  return buildsPromise;
}

const resultOf = (record, side) => RESULT_LABELS[record.end_reason === "draw" ? "draw" : record.winner === side ? "win" : "lose"];

/** ゲームへ渡す形(scripts/net/replay_launch.gd)。 */
function gameRecord(record, view, players) {
  return {deck_a: record.deck_a, deck_b: record.deck_b, seed: record.seed, actions: record.actions, view, players};
}

/** ゲームを開く iframe。準備ができたと言ってきたら記録を渡す。 */
function gameFrame(build, record) {
  const frame = html(`<iframe src="${APP_URL}?replay=1&build=${encodeURIComponent(build)}" title="リプレイ" allow="fullscreen; autoplay"></iframe>`);
  const onMessage = (event) => {
    if (event.origin !== APP_ORIGIN || event.source !== frame.contentWindow || event.data?.type !== "hourglass-replay-ready") return;
    frame.contentWindow.postMessage({type: "hourglass-replay", record}, APP_ORIGIN);
  };
  addEventListener("message", onMessage);
  onLeave(() => removeEventListener("message", onMessage));
  return frame;
}

/** 暗い空に立つ板の中で、ゲームが動く。keys は共有のボタン、note はその横の1行。 */
function theater(root, p, {result, title, lead, build, record, keys = [], note = null}) {
  const stage = html(`<section class="stage replay"><canvas class="scene" aria-hidden="true"></canvas>
    <div class="head"><h1 style="--n:${[...result + title].length + 1}"><span>${result}</span>${fold(title)}</h1><p>${lead.map(esc).join("　")}</p></div>
    <div class="screen"></div><div class="under"><div class="keys"></div></div></section>`);
  const head = stage.querySelector(".head"), screen = stage.querySelector(".screen"), under = stage.querySelector(".under"), row = stage.querySelector(".keys");
  row.append(...keys);
  if (note) under.append(note);
  root.append(stage);
  const wide = () => (narrow() ? root.clientWidth : Math.min(root.clientWidth - 112, WIDEST, Math.max((innerHeight - AROUND) / ASPECT, SMALLEST)));
  layout(stage, () => wide() * ASPECT + (narrow() ? ABOVE_NARROW + BELOW_NARROW : ABOVE + BELOW), (width, height, scene) => {
    const small = narrow(), w = wide(), h = w * ASPECT, left = (width - w) / 2, top = small ? ABOVE_NARROW : ABOVE, low = top + h - (small ? 20 : 46);
    drawScene(scene, width, height, p, {...poseOf(width, height), r: 0, disc: [0, -999], horizon: low, dunes: [[width * 0.7, low - 150, 0.1, 0.14], [width * 0.2, low - 110, 0.1, 0.08], [width * 0.95, low - 60, 0.07, 0.2]],
      fronts: [{top: low, bottom: height * 1.1, seed: 4, drift: small ? [] : [[-20, 60, width * 0.18], [width * 1.02, 74, width * 0.2]]}]});
    Object.assign(screen.style, {left: `${left}px`, top: `${top}px`, width: `${w}px`, height: `${h}px`});
    under.style.top = `${top + h + 26}px`;
    if (!small) { head.style.left = under.style.left = `${left - 10}px`; under.style.right = `${left - 10}px`; }
  });
  replayableBuilds().then(({builds}) => {
    if (!builds?.[build]) { screen.append(html("<p>この版の対局は再生できません</p>")); return; }
    const frame = gameFrame(build, record), full = html('<button class="key quiet">全画面で見る</button>');
    full.addEventListener("click", () => frame.requestFullscreen?.());
    screen.append(frame);
    row.append(full);
  });
}

async function profiles(uids) {
  const found = await authedBatchGet("players", uids.filter(Boolean), ["display_name", "icon_id", "title_id"]) || {};
  return Object.fromEntries(uids.map((uid) => {
    const fields = found[uid] || {};
    return [uid, {name: fields.display_name || DEFAULT_NAME, icon: fields.icon_id || DEFAULT_ICON, title: fields.title_id || DEFAULT_TITLE}];
  }));
}

async function callShare(action, matchId) {
  const token = await idToken();
  if (!token) return {message: "ログインが切れました。もう一度ログインしてください"};
  const response = await fetch(SHARE_URL, {
    method: "POST",
    headers: {"Authorization": `Bearer ${token}`, "Content-Type": "application/json"},
    body: JSON.stringify({action, match_id: matchId}),
  }).catch(() => null);
  if (!response) return {message: "通信に失敗しました。接続を確認してください"};
  const body = await response.json().catch(() => ({}));
  return response.ok ? body : {message: body.message || "共有できませんでした"};
}

/** 「共有リンクをコピー」と「共有を取り消す」。同じ対局には同じリンクを返す(GameDesign.md 32章)。 */
function shareKeys(matchId) {
  const note = html(`<p role="status">${fold("リンクを知っている人は、ログインせずに再生できる。相手の名前は「対戦相手」になる。")}</p>`);
  const revoke = html('<button class="key quiet" hidden>共有を取り消す</button>'), setShared = (id) => { revoke.hidden = !id; };
  const copy = copyKey("共有リンクをコピー", async () => {
    const body = await callShare("share", matchId);
    setShared(body.id);
    if (!body.id) note.innerHTML = fold(body.message || "共有できませんでした");
    return body.id && `${location.origin}/r/${body.id}`;
  }, "");
  callShare("status", matchId).then((body) => setShared(body.id));
  revoke.addEventListener("click", async () => {
    revoke.disabled = true;
    const {message} = await callShare("revoke", matchId);
    revoke.disabled = false;
    if (!message) setShared("");
    note.innerHTML = fold(message || "共有を取り消しました。リンクは「見つかりませんでした」になります");
  });
  return {keys: [copy, revoke], note};
}

/** 自分の対局(マイページの一覧から開く)。 */
export async function replayPage(root, today, matchId) {
  allLetters();
  const p = paletteOf(today), {uid} = currentUser(), found = await waitFor(root, p, TITLE, authedDoc(`match_records/${matchId}`).then(async (record) => {
    const view = record?.player_a === uid ? "a" : record?.player_b === uid ? "b" : "";
    return record && {record, view, names: view ? await profiles([record.player_a, record.player_b]) : {}};
  })).catch(() => null);
  if (!found) { notice(root, p, TITLE, UNREADABLE); return; }
  const {record, view, names} = found, players = {a: names[record.player_a], b: names[record.player_b]};
  if (!view) { notice(root, p, TITLE, NOT_FOUND); return; }
  theater(root, p, {
    result: resultOf(record, view), title: `${players[view === "a" ? "b" : "a"].name}との対局`,
    lead: [when(Number(record.finished_at) || 0), KIND_LABELS[record.kind] ?? record.kind, view === "a" ? "先手" : "後手", `${record.turns}手`],
    build: record.build, record: gameRecord(record, view, players), ...shareKeys(matchId),
  });
}

/** 共有リンク /r/{id}。ログインせずに再生できる。 */
export async function sharedReplayPage(root, today, shareId) {
  allLetters();
  const p = paletteOf(today), replay = await waitFor(root, p, TITLE, fetch(`/r/${shareId}.json`, {cache: "no-store"}).then((response) => (response.ok ? response.json() : null))).catch(() => undefined);
  if (!replay) { notice(root, p, TITLE, replay === null ? NOT_FOUND : UNREADABLE); return; }
  theater(root, p, {
    result: resultOf(replay, replay.view), title: `${replay.players[replay.view].name}の対局`, lead: [when(replay.finished_at), `${replay.turns}手`],
    build: replay.build, record: gameRecord(replay, replay.view, replay.players),
  });
}
