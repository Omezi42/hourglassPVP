// 共有リンク /d/{code} のデッキ(GameDesign.md 32章)。中身は Pages Functions の /d/{code}.json から読む。
import {currentUser} from "./auth.js";
import {BY_ID, compareByCost, formOf, healthOf, paletteOf} from "./data.js";
import {drawOnce, drawScene, drawStamp, loadImage, markUrl} from "./engine.js";
import {allLetters, copyKey, esc, fold, html, named, narrow, onLeave} from "./dom.js";
import {UNREADABLE, drawRidge, ground, leaderOf, notice, plant, ridge} from "./dunes.js";
import {authedRequest} from "./firestore.js";
import {goToLogin} from "./login.js";
import {effectHtml, layout, poseOf} from "./stage.js";
import {placed} from "./toy.js";

// 受け取り箱に置ける件数(GameDesign.md 32章)。ゲームが受け取ると空く
const INBOX_LIMIT = 10;
// 砂丘の最後の頂は、このコスト以上をまとめる(GameDesign.md 32章)
const TOP_COST = 8;
const TILE = 116, STAMP = 78, NEAR = "600px 0px";
const costLabel = (cost) => (cost === TOP_COST ? `${cost}+` : cost);

export const DECK_PATH = /^\/d\/(\d{8})$/;

const found = new Map();
/** {name, cards, entries: [{card, count}]}。無いコードは null。 */
function deckOf(code) {
  if (!found.has(code)) {
    found.set(code, fetch(`/d/${code}.json`).then(async (response) => {
      if (response.status === 404) return null;
      if (!response.ok) throw new Error(`/d/${code}: ${response.status}`);
      const deck = await response.json();
      return {...deck, entries: parseDeckText(deck.cards)};
    }));
    found.get(code).catch(() => found.delete(code));
  }
  return found.get(code);
}
/** `CardDeckCode.to_text()` の「id*枚数」を `,` で連ねた形を、コスト順の [{card, count}] へ戻す。 */
const parseDeckText = (text) => text.split(",").map((part) => part.split("*")).map(([id, count]) => ({card: BY_ID[id], count: parseInt(count, 10) || 0}))
  .filter(({card, count}) => card && count > 0).sort((a, b) => compareByCost(a.card, b.card));

const faceOf = (deck) => leaderOf(deck.entries.map(({card}) => card.id));
/** ページの色を決めるカード。読めない・砂時計が無いときは null。 */
export const deckColor = (code) => deckOf(code).then((deck) => deck && faceOf(deck)).catch(() => null);

/** 受け取り箱へ置く。結果の1行を返す。 */
async function sendToGame(deck) {
  const inbox = `players/${currentUser().uid}/deck_inbox`, listed = await authedRequest(`${inbox}?pageSize=${INBOX_LIMIT}`);
  if (!listed) return "ログインが切れました。もう一度ログインしてください";
  if (!listed.ok) return "追加できませんでした";
  if (((await listed.json()).documents ?? []).length >= INBOX_LIMIT) return "ゲームを開いて受け取ってから追加してください";
  const created = await authedRequest(inbox, {method: "POST", fields: {name: deck.name, cards: deck.cards, sent_at: Math.floor(Date.now() / 1000)}});
  return created?.ok ? "追加しました。ゲームでデッキ一覧を開くと入っています" : "追加できませんでした";
}

export async function deckPage(root, color, code) {
  allLetters();
  const p = paletteOf(color), deck = await deckOf(code).catch(() => undefined);
  if (!deck) { notice(root, p, "デッキ", deck === null ? "見つかりませんでした" : UNREADABLE); return; }
  const {entries} = deck, total = entries.reduce((sum, {count}) => sum + count, 0), columns = Array.from({length: TOP_COST + 1}, () => []);
  for (const entry of entries) columns[Math.min(entry.card.cost, TOP_COST)].push(entry);
  const counts = columns.map((column) => column.reduce((sum, {count}) => sum + count, 0)), user = currentUser();

  const stage = html(`<section class="stage numbers decked"><canvas class="scene" aria-hidden="true"></canvas><div class="behind"></div><canvas class="scene sand" aria-hidden="true"></canvas>
    <div class="head"><h1>${fold(deck.name)}</h1><p>${total}枚　デッキコード <b class="code">${code}</b></p>
      <div class="keys"><button class="key add">ゲームに追加</button></div><p class="say" role="status">${user ? `${esc(user.loginId)} のデッキ一覧へ` : "ログインすると追加できます"}</p></div>
    <div class="labels" role="img" aria-label="コストごとの枚数: ${counts.map((count, cost) => `コスト${cost === TOP_COST ? `${cost}以上` : cost} ${count}枚`).join("、")}"></div></section>`);
  stage.querySelector(".keys").append(copyKey("コードをコピー", () => code), copyKey("リンクをコピー", () => location.href));
  root.append(stage);
  layout(stage, () => (narrow() ? 860 : 700), (width, height, scene) => costDunes(stage, scene, width, height, p, counts, faceOf(deck)));
  const add = stage.querySelector(".add"), say = stage.querySelector(".say");
  add.addEventListener("click", async () => {
    if (!currentUser()) { goToLogin(); return; }
    add.disabled = true;
    say.innerHTML = fold(await sendToGame(deck));
    add.disabled = false;
  });

  const list = html(`<section class="wide"><div class="columns">${columns.map((column, cost) => `<div class="column${column.length ? "" : " empty"}"><i class="gemcost" aria-hidden="true">${costLabel(cost)}</i><ul>${column.map(tile).join("")}</ul></div>`).join("")}</div></section>`);
  ground(root, p).append(list);
  fillTiles(list, p);
}

/** 頂の高さがコストごとの枚数の砂丘と、日の前に立つデッキの器。 */
function costDunes(stage, scene, width, height, p, counts, face) {
  const small = narrow(), title = stage.querySelector("h1"), room = small ? title.clientWidth - 2 : 540;
  // 長い名前も1行に収める
  title.style.fontSize = `${Math.max(Math.min(small ? 52 : 76, room / title.textContent.length), small ? 26 : 34)}px`;
  const edge = small ? 10 : 56, step = (width - edge * 2) / counts.length, base = height - (small ? 104 : 116), full = small ? 150 : 210;
  const most = Math.max(...counts, 1), xs = counts.map((_, i) => edge + step * (i + 0.5)), {peaks, crest} = ridge(xs, counts.map((count) => count / most), base, full, [[-60, base], [width + 60, base]], 0.7);
  const r = small ? 118 : 168, disc = small ? [width * 0.6, 462] : [width * 0.73, 300];
  const pose = {...poseOf(width, height), disc, r, horizon: base - 80, dunes: [[width * 0.55, base - 190, 0.14, 0.2], [width * 0.3, base - 130, 0.1, 0.1], [width * 0.97, base - 130, 0.08, 0.2]]};
  drawScene(scene, width, height, p, {...pose, fronts: []});
  drawRidge(stage.querySelector(".sand"), width, height, p, pose, crest);
  const behind = stage.querySelector(".behind");
  behind.replaceChildren();
  if (face) plant(behind, face, disc[0], disc[1] + r * (small ? 0.94 : 0.98), r * 1.95, p);
  stage.querySelector(".labels").innerHTML = counts.map((count, cost) => `${count ? `<b class="peak" style="left:${xs[cost]}px;top:${peaks[cost][1] - (small ? 28 : 38)}px">${count}</b>` : ""}<i class="gemcost" style="left:${xs[cost]}px;top:${base + (small ? 10 : 14)}px">${costLabel(cost)}</i>`).join("");
}

function tile({card, count}) {
  const nums = card.is_spell ? "" : `${card.initial_attack ? `<span class="mini atk">${card.initial_attack}</span>` : ""}<span class="mini hp">${healthOf(card)}</span>`;
  return `<li><a href="/c/${card.id}"><span class="art"><canvas data-id="${card.id}" width="1" height="1"${card.is_spell ? ' class="stamp"' : ""} aria-hidden="true"></canvas>${nums}</span>${named(card.display_name, "", count > 1 ? `<em>×${count}</em>` : "")}<p>${effectHtml(card)}</p></a></li>`;
}
function fillTiles(list, p) {
  let queue = Promise.resolve();
  const watch = new IntersectionObserver((entries) => {
    for (const {target, isIntersecting} of entries) {
      if (!isIntersecting) continue;
      watch.unobserve(target);
      const card = BY_ID[target.dataset.id];
      queue = queue.then(async () => {
        if (!target.isConnected) return;
        if (card.is_spell) drawStamp(target, await loadImage(markUrl(await formOf(card), "#fff")), STAMP, p);
        else await drawOnce(card, target, TILE, placed(card));
      }).catch(() => {});
    }
  }, {rootMargin: NEAR});
  for (const canvas of list.querySelectorAll("canvas")) watch.observe(canvas);
  onLeave(() => watch.disconnect());
}
