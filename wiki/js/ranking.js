// ランキング(GameDesign.md 32章)。ゲーム内のランキング(28章)と同じ上位30人を、段位の坂に立つ旗と表で出す。
import {paletteOf} from "./data.js";
import {drawScene} from "./engine.js";
import {allLetters, esc, fold, html, named, narrow} from "./dom.js";
import {UNREADABLE, drawRidge, ground, notice, waitFor, when} from "./dunes.js";
import {readPublicStats} from "./firestore.js";
import {layout, poseOf} from "./stage.js";

const TITLE = "ランキング";
// RankRules(scripts/logic/rank_rules.gd)の段位。[キー, 名前, 段の数, 昇段に要る★]
const BRACKETS = [["bronze", "ブロンズ", 3, 2], ["silver", "シルバー", 4, 3], ["gold", "ゴールド", 5, 4]];
const LADDER = [
  ...BRACKETS.flatMap(([metal, name, steps, need]) => Array.from({length: steps}, (_, i) => ({key: `${metal}${i + 1}`, metal, mark: i + 1, name: `${name}${i + 1}`, first: i ? "" : name, need}))),
  {key: "platinum", metal: "platinum", mark: "", name: "プラチナ", first: "プラチナ", need: 0},
];
const LAST = LADDER.length - 1;
const NAMED_RANKS = 3, FLAGS = 5, TWO_COLUMNS = 10;

const placeOf = (row) => Math.max(LADDER.findIndex((tier) => tier.key === row.tier), 0);
const medal = (tier, dim = false) => `<span class="medal ${tier.metal}${dim ? " dim" : ""}" aria-hidden="true"><b>${tier.mark}</b></span>`;
const face = (row) => `<img src="/icons/${encodeURIComponent(row.icon)}.webp" alt="">`;

export async function rankingPage(root, today) {
  allLetters();
  const p = paletteOf(today), titlesRead = fetch("/data/profile.json").then((response) => response.json()).catch(() => ({titles: {}}));
  const found = await waitFor(root, p, TITLE, Promise.all([readPublicStats("wiki_ranking"), titlesRead])).catch(() => null);
  if (!found) { notice(root, p, TITLE, UNREADABLE); return; }
  const [ranking, {titles}] = found, rows = ranking?.rows ?? [];
  if (!rows.length) { notice(root, p, TITLE, "今シーズンの対局は、まだありません"); return; }

  const stage = html(`<section class="stage numbers"><canvas class="scene" aria-hidden="true"></canvas><div class="behind" aria-hidden="true"></div><canvas class="scene sand" aria-hidden="true"></canvas>
    <div class="head"><h1>${TITLE}</h1><p>ランクマッチ ${Number(ranking.season.split("-")[1])}月のシーズン、上位${rows.length}人</p></div><div class="labels" aria-hidden="true"></div></section>`);
  root.append(stage);
  layout(stage, () => (narrow() ? 600 : 690), (width, height, scene) => slope(stage, scene, width, height, p, rows));
  ground(root, p).append(html(`<section><ol class="standings${rows.length > TWO_COLUMNS ? " two" : ""}">${rows.map((row, i) => standing(row, i, titles[row.title])).join("")}</ol>
    <p class="hint">${fold(`毎日5時に数え直す。最終更新 ${when(ranking.updated_at)}。いまの順位はゲームのランク画面で見られる。`)}</p></section>`));
}

function standing(row, i, title) {
  const tier = LADDER[placeOf(row)], stars = Math.min(row.stars, tier.need);
  const progress = tier.need ? `<span class="stars" role="img" aria-label="★${stars}"><b>${"★".repeat(stars)}</b><i>${"★".repeat(tier.need - stars)}</i></span>` : `<span class="stars" aria-label="レート${row.rating}">${row.rating}</span>`;
  return `<li><strong>${i + 1}</strong><span class="face">${face(row)}</span><span class="who">${named(row.name)}${title ? `<small>${esc(title)}</small>` : ""}</span>${medal(tier)}<span class="tier">${tier.name}</span>${progress}</li>`;
}

/** 段位の坂。徽章を登り坂に並べ、上位の人の旗をいまの段位に立てる。 */
function slope(stage, scene, width, height, p, rows) {
  const small = narrow(), edge = small ? 26 : 96, low = height - (small ? 150 : 158), high = small ? 270 : 262, size = small ? 22 : 46;
  const xs = LADDER.map((_, i) => edge + (width - edge * 2) * i / LAST);
  const yOf = (i) => { const u = i / LAST; return low + (high - low) * (0.18 * u + 0.82 * u * u * (3 - 2 * u)); };
  const pose = {...poseOf(width, height), disc: [xs[LAST] - (small ? 16 : 40), high - (small ? 34 : 60)], r: small ? 78 : 138, horizon: low - 60,
    dunes: [[width * 0.45, low - 170, 0.1, 0.1], [width * 0.12, low - 120, 0.1, 0.07], [width * 0.8, low - 150, 0.1, 0.2]]};
  drawScene(scene, width, height, p, {...pose, fronts: []});
  drawRidge(stage.querySelector(".sand"), width, height, p, pose, [[-60, low + 16], ...xs.map((x, i) => [x, yOf(i)]), [width + 120, high + 26]]);

  const reached = Math.max(...rows.map(placeOf));
  stage.querySelector(".labels").innerHTML = LADDER.map((tier, i) => {
    const name = tier.first && `<span class="bracket" style="left:${xs[i] + (small ? (i === LAST ? -14 : 14) : 0)}px;top:${yOf(i) + size * 1.55 + (small ? 22 : 8)}px">${tier.first}</span>`;
    return `<span class="step" style="left:${xs[i]}px;top:${yOf(i) + size * 0.36}px;--m:${size}px">${medal(tier, i > reached)}</span>${name}`;
  }).join("");

  const crowds = Map.groupBy ? Map.groupBy(rows, placeOf) : rows.reduce((map, row) => map.set(placeOf(row), [...(map.get(placeOf(row)) ?? []), row]), new Map());
  const most = small ? 1 : FLAGS, tall = small ? 44 : 84;
  stage.querySelector(".behind").innerHTML = [...crowds].map(([i, people]) => {
    // いちばん上の人を真ん中に高く、続く人を左右へ低く。手前ほどあとに描く
    const flags = people.slice(0, most).map((row, k) => {
      const lift = tall + (k ? -k * 11 : small ? 8 : 18), d = small ? 26 : k ? 38 : 50, x = xs[i] + (k % 2 ? -1 : 1) * Math.ceil(k / 2) * 30, rank = rows.indexOf(row);
      const name = !k && !small && rank < NAMED_RANKS ? `<b>${rank + 1}位 ${esc(row.name)}</b>` : "";
      return `<span class="flag" style="left:${x}px;top:${yOf(i) - lift - d}px;height:${lift + d + 24}px;--d:${d}px"><i>${face(row)}</i>${name}</span>`;
    });
    const count = !small && people.length > most ? `<span class="crowd" style="left:${xs[i]}px;top:${yOf(i) - tall - 96}px">${people.length}人</span>` : "";
    return flags.reverse().join("") + count;
  }).join("");
}
