// みんなの統計(GameDesign.md 32章)。public_stats/ の集計を版と対局の種別で絞り、カードの勝率を砂丘の高さで見せる。
import {BY_ID, CARDS, paletteOf} from "./data.js";
import {drawScene} from "./engine.js";
import {esc, fold, html, narrow} from "./dom.js";
import {UNREADABLE, amount, drawRidge, ends, facts, fillChips, ground, notice, percent, plant, rateRow, ridge, riseRidge, share, waitFor, when} from "./dunes.js";
import {readPublicStats} from "./firestore.js";
import {layout, poseOf} from "./stage.js";

const TITLE = "みんなの統計", ALL_BUILDS = "all";
// これより少ない局数の勝率は出さない(GameDesign.md 32章)
const MIN_GAMES = 20;
const PEAKS = 10, PEAKS_NARROW = 5, WIDEST_STEP = 240, CHIP = 46;
const ENDS = [["hp", "HP"], ["surrender", "投了"], ["timeout", "時間切れ"], ["draw", "引き分け"]];
const SORTS = {
  games: ["よく使われている順", (a, b) => b.g - a.g || b.rate - a.rate],
  rate: ["よく勝っている順", (a, b) => b.rate - a.rate || b.g - a.g],
};

/** build_id は書き出した時刻(UTC)の "YYYYMMDD-HHMMSS"。 */
function buildLabel(build) {
  const match = /^(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})$/.exec(build);
  if (!match) return build;
  const [y, mo, d, h, mi, s] = match.slice(1).map(Number);
  return new Date(Date.UTC(y, mo - 1, d, h, mi, s)).toLocaleString("ja-JP", {timeZone: "Asia/Tokyo", year: "numeric", month: "numeric", day: "numeric", hour: "numeric", minute: "2-digit"});
}

function mergeKinds(doc, kinds) {
  const merged = {games: 0, decided: 0, first_wins: 0, turns: 0, end: {}, cards: {}};
  for (const kind of kinds) {
    const stats = doc?.kinds?.[kind];
    if (!stats) continue;
    for (const key of ["games", "decided", "first_wins", "turns"]) merged[key] += stats[key] || 0;
    for (const [reason, count] of Object.entries(stats.end ?? {})) merged.end[reason] = (merged.end[reason] ?? 0) + count;
    for (const [id, {g = 0, w = 0}] of Object.entries(stats.cards ?? {})) {
      const target = (merged.cards[id] ??= {g: 0, w: 0});
      target.g += g; target.w += w;
    }
  }
  return merged;
}

const sortKeys = (tone) => `<div class="kinds ${tone}" role="group" aria-label="並べ方">${Object.entries(SORTS).map(([key, [label]]) => `<button data-sort="${key}">${label}</button>`).join("")}</div>`;

export async function statsPage(root, today) {
  const p = paletteOf(today), found = await waitFor(root, p, TITLE, Promise.all([readPublicStats("wiki_index"), readPublicStats("wiki_all")])).catch(() => null);
  if (!found) { notice(root, p, TITLE, UNREADABLE); return; }
  const [index, all] = found;
  if (!index?.builds?.length || !all) { notice(root, p, TITLE, "集計は、まだありません"); return; }

  const state = {sort: "games", room: false, doc: all}, builds = index.builds.map(({build, games}, i) => `<option value="${esc(build)}">${i ? "" : "最新の版 "}${esc(buildLabel(build))}(${games}局)</option>`);
  const stage = html(`<section class="stage numbers"><canvas class="scene" aria-hidden="true"></canvas><div class="behind"></div><canvas class="scene sand" aria-hidden="true"></canvas>
    <div class="head"><h1>${TITLE}</h1><p>${fold("人どうしの対戦だけを数えている。砂丘の高さが、そのカードを入れたデッキの勝率。")}<span class="dash">点線が50%。</span></p>${sortKeys("")}</div>
    <div class="sieve"><select aria-label="版"><option value="${ALL_BUILDS}">全期間(${index.games}局)</option>${builds.join("")}</select>
      <div class="kinds" role="group" aria-label="対局の種類"><button data-room="">ランクマッチだけ</button><button data-room="1">ルームマッチも</button></div></div>
    <div class="labels"></div></section>`);
  root.append(stage);
  const box = ground(root, p), plate = html("<section></section>");
  const table = html(`<section class="wide"><div class="over"><h2>カードごとの成績</h2>${sortKeys("dark")}</div><p class="hint">${fold("勝率は、そのカードを入れたデッキが勝った割合。カードの強さそのものではない。")}</p>
    <ol class="ledger parts"></ol><div class="rest"></div><p class="hint">毎日5時に数え直す。最終更新 ${when(index.updated_at)}</p></section>`);
  box.append(plate, table);

  let enough = [], paint = () => {};
  layout(stage, () => (narrow() ? 870 : 830), (width, height, scene) => { paint = duneOf(stage, scene, width, height, p, () => enough); });

  const render = () => {
    const stats = mergeKinds(state.doc, state.room ? ["ranked", "room"] : ["ranked"]), sides = stats.games * 2;
    const rows = Object.entries(stats.cards).filter(([id, {g}]) => BY_ID[id] && g).map(([id, {g, w}]) => ({card: BY_ID[id], g, w, rate: w / g}));
    const few = rows.filter((row) => row.g < MIN_GAMES).sort(SORTS.games[1]), unused = CARDS.length - rows.length;
    enough = rows.filter((row) => row.g >= MIN_GAMES).sort(SORTS[state.sort][1]);
    plate.innerHTML = facts([["対局", amount(stats.games, "局")], ["先手の勝率", share(stats.first_wins, stats.decided, 1)], ["1局の長さ", stats.games ? amount((stats.turns / stats.games).toFixed(1), "手") : "—"], ["決着", stats.games ? ends(ENDS.map(([key, label]) => [label, stats.end[key] ?? 0])) : "—"]]);
    table.querySelector(".ledger").innerHTML = enough.map(({card, g, w}) => rateRow({card, name: card.display_name, count: `${g}回`, part: percent(g, sides), wins: w, decided: g})).join("");
    table.querySelector(".rest").innerHTML = `${few.length ? `<h3>${MIN_GAMES}局に届かないカード</h3><p class="few">${few.map(({card, g}) => `<a href="/c/${card.id}">${esc(card.display_name)}<i>${g}</i></a>`).join("")}</p>` : ""}
      ${unused ? `<p class="hint">ほかの${unused}枚は、まだ使われていません</p>` : ""}`;
    for (const button of root.querySelectorAll("[data-sort]")) button.setAttribute("aria-pressed", button.dataset.sort === state.sort);
    for (const button of root.querySelectorAll("[data-room]")) button.setAttribute("aria-pressed", Boolean(button.dataset.room) === state.room);
    fillChips(table, CHIP, p);
    paint();
  };
  root.addEventListener("click", (event) => {
    const {sort, room} = event.target.closest("[data-sort], [data-room]")?.dataset ?? {};
    if (sort) state.sort = sort;
    else if (room !== undefined) state.room = Boolean(room);
    else return;
    render();
  });
  const select = stage.querySelector("select");
  select.addEventListener("change", async () => {
    const build = select.value, doc = await readPublicStats(build === ALL_BUILDS ? "wiki_all" : `wiki_b${build}`).catch(() => undefined);
    if (build !== select.value) return;
    if (doc === undefined) { notice(root, p, TITLE, UNREADABLE); return; }
    state.doc = doc;
    render();
  });
  render();
}

/** 先頭のカードが立つ砂丘。返す関数を呼ぶたびに、いまの並びで盛り上がり直す。 */
function duneOf(stage, scene, width, height, p, rowsNow) {
  const small = narrow(), most = small ? PEAKS_NARROW : PEAKS, edge = small ? 6 : 56, base = height - (small ? 138 : 146), full = small ? 270 : 320;
  const sand = stage.querySelector(".sand"), behind = stage.querySelector(".behind"), labels = stage.querySelector(".labels"), feet = base - full * 0.2;
  behind.replaceChildren(html(`<span class="half" style="top:${base - full / 2}px"><b>勝率50%</b></span>`));
  let turn = 0;
  return async () => {
    const mine = ++turn, top = rowsNow().slice(0, most), step = Math.min((width - edge * 2) / Math.max(top.length, 1), WIDEST_STEP), from = (width - step * top.length) / 2;
    const xs = top.map((_, i) => from + step * (i + 0.5)), {peaks, crest} = ridge(xs, top.map((row) => row.rate), base, full, [[-80, feet], [width + 80, feet]]);
    const [x, y] = peaks[0] ?? [width * 0.24, feet], pose = {...poseOf(width, height), disc: [x + 10, y - (small ? 40 : 46)], r: small ? 66 : 92, horizon: base - 90,
      dunes: [[width * 0.7, base - 250, 0.1, 0.16], [width * 0.3, base - 190, 0.12, 0.08], [width * 0.95, base - 150, 0.07, 0.2]]};
    drawScene(scene, width, height, p, {...pose, fronts: []});
    labels.replaceChildren();
    if (!top.length) {
      drawRidge(sand, width, height, p, pose, crest);
      labels.append(html(`<p class="bare" style="top:${base - 20}px">${fold(`${MIN_GAMES}局以上使われたカードは、まだありません`)}</p>`));
      return;
    }
    await riseRidge(sand, width, height, p, pose, crest, base);
    if (mine !== turn) return;
    labels.innerHTML = top.map(({card, g, w}, i) => `<a href="/c/${card.id}" style="left:${xs[i] - step / 2}px;width:${step}px;top:${base + 4}px"><strong>${percent(w, g)}</strong><b>${esc(card.display_name)}</b><span>${g}回</span></a>`).join("");
    for (const [i, {card}] of top.entries()) {
      if (mine !== turn) return;
      await plant(labels, card, xs[i], peaks[i][1], small ? 82 : 104, p);
    }
  };
}
