// マイページ(GameDesign.md 32章 / Architecture.md 10.21節)。自分のオンライン対戦の全件とその分析。
import {currentUser} from "./auth.js";
import {BY_ID, compareByCost, paletteOf} from "./data.js";
import {drawScene} from "./engine.js";
import {allLetters, esc, fold, html, named, narrow} from "./dom.js";
import {UNREADABLE, chip, drawRidge, ends, facts, fillChips, ground, leaderOf, notice, percent, plant, rateRow, ridge, share, unroll, waitFor, when} from "./dunes.js";
import {authedBatchGet, authedDoc, authedQuery} from "./firestore.js";
import {CPU_KIND_KEY, KIND_LABELS, RECORD_FIELDS, analyze, deckKey, toMyGame} from "./mypage_stats.js";
import {layout, poseOf} from "./stage.js";

const TITLE = "マイページ", DEFAULT_NAME = "ゲスト", DEFAULT_DECK_NAME = "デッキ";
// 一覧に無いデッキは、コストの高い順にこの枚数のカード名で呼ぶ
const DECK_HINT_CARDS = 3;
// batchGet へ一度に渡す文書の数
const NAME_BATCH = 100;
const DUNES = 5, STEADY_GAMES = 5, SHOWN_GAMES = 8, SHOWN_CARDS = 16;
const RESULT_LABELS = {win: "勝ち", lose: "負け", draw: "分け"};
const ENDS = [["hp", "HP"], ["surrender", "投了"], ["timeout", "時間切れ"]];
const lossesOf = (tally) => tally.decided - tally.wins, drawsOf = (tally) => tally.games - tally.decided;
const recordText = (tally) => `${tally.wins}勝 ${lossesOf(tally)}敗${drawsOf(tally) ? ` ${drawsOf(tally)}分け` : ""}`;

async function myRecords(uid) {
  const select = {fields: RECORD_FIELDS.map((fieldPath) => ({fieldPath}))};
  const query = (side) => authedQuery({select, from: [{collectionId: "match_records"}], where: {fieldFilter: {field: {fieldPath: side}, op: "EQUAL", value: {stringValue: uid}}}});
  const [asFirst, asSecond] = await Promise.all([query("player_a"), query("player_b")]);
  return asFirst && asSecond && [...asFirst, ...asSecond];
}
async function displayNames(uids) {
  const names = {};
  for (let i = 0; i < uids.length; i += NAME_BATCH) {
    const found = await authedBatchGet("players", uids.slice(i, i + NAME_BATCH), ["display_name"]);
    for (const [uid, fields] of Object.entries(found ?? {})) names[uid] = fields.display_name;
  }
  return names;
}
/** 読めなければ null。 */
async function readMine(uid) {
  const [records, player] = await Promise.all([myRecords(uid), authedDoc(`players/${uid}`)]);
  if (!records || !player) return null;
  const games = records.map((record) => toMyGame(record, uid)).sort((a, b) => b.finishedAt - a.finishedAt);
  return {games, player, names: await displayNames([...new Set(games.map((game) => game.opponentUid).filter(Boolean))])};
}

/** デッキの呼び名。ゲームの一覧に同じ30枚があればその名前、無ければコストの高いカードの名前。 */
function deckNamer(player) {
  const names = new Map((player.decks ?? []).map((deck) => [deckKey(deck.ids ?? []), deck.name || DEFAULT_DECK_NAME]));
  const nameOf = (ids, hints = DECK_HINT_CARDS) => names.get(deckKey(ids)) ??
    `${[...new Set(ids)].map((id) => BY_ID[id]).filter(Boolean).sort((a, b) => compareByCost(b, a)).slice(0, hints).map((card) => card.display_name).join("・")}など`;
  nameOf.given = (ids) => names.has(deckKey(ids));
  return nameOf;
}

export async function mypagePage(root, today) {
  allLetters();
  const p = paletteOf(today), found = await waitFor(root, p, TITLE, readMine(currentUser().uid)).catch(() => null);
  if (!found) { notice(root, p, TITLE, UNREADABLE); return; }
  const {games, player, names} = found, nameOf = deckNamer(player), result = analyze(games), cpu = player.stats_kinds?.[CPU_KIND_KEY] ?? {};
  const cpuFact = ["CPU戦", share(cpu.wins ?? 0, cpu.games ?? 0), `${cpu.games ?? 0}局 ${cpu.wins ?? 0}勝`];
  if (!games.length) {
    notice(root, p, TITLE, "オンライン対戦の記録は、まだありません");
    ground(root, p).append(html(`<section>${facts([cpuFact])}</section>`));
    return;
  }

  const stage = html(`<section class="stage numbers"><canvas class="scene" aria-hidden="true"></canvas><div class="behind"></div><canvas class="scene sand" aria-hidden="true"></canvas>
    <div class="head"><h1>${TITLE}</h1></div><p class="sunrate"><b>${share(result.total.wins, result.total.decided)}</b></p>
    <p class="tally"><strong>${games.length}局</strong>${recordText(result.total)}<span class="dash"><br>砂丘の高さがデッキの勝率。点線が50%</span></p><div class="labels"></div></section>`);
  root.append(stage);
  layout(stage, () => (narrow() ? 900 : 750), (width, height, scene) => sunAndDunes(stage, scene, width, height, p, result, nameOf));

  const box = ground(root, p), add = (markup) => { const section = html(markup); box.append(section); return section; };
  const table = (title, kind, rows, shown = rows.length, unit = "", hint = "") => {
    const section = add(`<section class="wide"><h2>${fold(title)}</h2>${hint && `<p class="hint">${fold(hint)}</p>`}<ol class="ledger ${kind}"></ol></section>`);
    unroll(section.querySelector("ol"), rows, shown, unit, () => fillChips(section, 46, p));
  };
  const rowOf = (group, name, card = null) => rateRow({card, name, count: `${group.games}局`, wins: group.wins, decided: group.decided, faint: group.games < STEADY_GAMES});

  const list = add('<section class="wide"><h2>指した対局</h2><ol class="games"></ol></section>');
  unroll(list.querySelector("ol"), games.map((game) => gameRow(game, nameOf, names)), SHOWN_GAMES, "局", () => fillChips(list, 56, p));
  const {first, second, end, total} = result, both = ENDS.map(([key, label]) => [label, end[key].win + end[key].lose]);
  add(`<section>${facts([["先手の勝率", share(first.wins, first.decided), `${first.games}局`], ["後手の勝率", share(second.wins, second.decided), `${second.games}局`], cpuFact,
    ["決着", ends([...both, ["引き分け", drawsOf(total)]]), ENDS.map(([key, label]) => `${label} ${end[key].win}勝${end[key].lose}敗`).join("　")]])}</section>`);
  const others = result.decks.slice(DUNES);
  if (others.length) table("ほかのデッキ", "one", others.map((group) => rowOf(group, nameOf(group.sample.myDeck))), SHOWN_GAMES, "つ");
  const foes = result.opponentCards.filter((group) => BY_ID[group.key]);
  table("相手が入れていたカード", "", foes.map((group) => rowOf(group, BY_ID[group.key].display_name, BY_ID[group.key])), SHOWN_CARDS, "枚", "そのカードを入れた相手と戦ったときの、自分の勝率。");
  table("月ごとの勝率", "one", result.months.map((group) => rowOf(group, `${group.key.slice(0, 4)}年${Number(group.key.slice(5))}月`)));
}

function gameRow(game, nameOf, names) {
  const mine = leaderOf(game.myDeck), foe = leaderOf(game.opponentDeck);
  return `<li><a href="/#replay/${game.id}"><strong class="${game.result}">${RESULT_LABELS[game.result]}</strong>
    <span class="versus">${chip(mine)}<span class="mine">${named(nameOf(game.myDeck, 1))}</span><i>対</i>${chip(foe)}<span class="foe">${named(names[game.opponentUid] || DEFAULT_NAME)}</span></span>
    <span class="n">${KIND_LABELS[game.kind] ?? esc(game.kind)}</span><span class="n">${game.first ? "先手" : "後手"}</span><span class="n">${game.turns}手</span><time>${when(game.finishedAt)}</time><span class="watch">再生</span></a></li>`;
}

/** 通算の勝率ぶん砂が溜まった日と、高さが勝率のデッキの砂丘(ゲームの戦績画面と同じ。19章)。 */
function sunAndDunes(stage, scene, width, height, p, result, nameOf) {
  const small = narrow(), decks = result.decks.slice(0, DUNES), rateOf = (tally) => (tally.decided ? tally.wins / tally.decided : 0.5);
  const from = small ? 6 : width * 0.4, to = width - (small ? 6 : 40), step = (to - from) / Math.max(decks.length, 1), base = height - 146, full = small ? 215 : 380;
  const xs = decks.map((_, i) => from + step * (i + 0.5)), feet = small ? [[-80, base - 60], [width + 80, base - 60]] : [[from - 100, base - 26], [width + 90, base - 60]];
  const {peaks, crest} = ridge(xs, decks.map(rateOf), base, full, feet);
  if (!small) crest.unshift([-60, base - 40], [width * 0.2, base - 14]);
  const disc = small ? [width * 0.5, 264] : [width * 0.2, 350], r = small ? 100 : 158;
  const dunes = small ? [[width * 0.7, base - 170, 0.1, 0.16], [width * 0.3, base - 120, 0.1, 0.1], [width * 0.97, base - 90, 0.08, 0.2]] : [[width * 0.66, base - 150, 0.13, 0.16], [width * 0.4, base - 74, 0.06, 0.1], [width * 0.97, base - 110, 0.08, 0.2]];
  const pose = {...poseOf(width, height), disc, r, fill: rateOf(result.total), horizon: base - 60, dunes};
  // 溜まった砂が見えるように、日の色を空へ寄せる
  drawScene(scene, width, height, {...p, discColor: p.discColor.map((v, i) => v * 0.42 + p.skyLow[i] * 0.5)}, {...pose, fronts: []});
  drawRidge(stage.querySelector(".sand"), width, height, p, pose, crest);
  Object.assign(stage.querySelector(".sunrate").style, {left: `${disc[0] - r}px`, top: `${disc[1] - r}px`, width: `${r * 2}px`, height: `${r * 2}px`});
  Object.assign(stage.querySelector(".tally").style, small ? {left: 0, width: "100%", top: `${disc[1] + r + 12}px`} : {left: `${disc[0] - r}px`, width: `${r * 2}px`, top: `${base + 14}px`});
  stage.querySelector(".behind").replaceChildren(html(`<span class="half fromleft" style="top:${base - full / 2}px;left:${small ? 0 : from - 60}px"><b>勝率50%</b></span>`));
  const labels = stage.querySelector(".labels");
  const label = (ids) => (nameOf.given(ids) ? named(nameOf(ids)) : `<b>${fold(nameOf(ids, 1))}</b>`);
  labels.innerHTML = decks.map((deck, i) => `<div class="mound${deck.games < STEADY_GAMES ? " faint" : ""}"><span class="deckname" style="left:${xs[i] - step / 2}px;width:${step}px;top:${base + 4}px"><strong>${percent(deck.wins, deck.decided)}</strong>${label(deck.sample.myDeck)}<span>${deck.games}局</span></span></div>`).join("");
  decks.forEach((deck, i) => { const leader = leaderOf(deck.sample.myDeck); if (leader) plant(labels.children[i], leader, xs[i], peaks[i][1], small ? 84 : 122, p); });
}
