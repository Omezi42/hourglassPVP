// カードのページ: 舞台・この器の一生・みんなの対局で・同じ刻のカード(GameDesign.md 32章「カードのページ」)。
import {drawLayer, vessel} from "./engine.js";
import {cardsIn, eraOf, paletteOf} from "./data.js";
import {esc, fold, html, onLeave} from "./dom.js";
import {readPublicStats} from "./firestore.js";
import {cardStage} from "./stage.js";
import {fallen, flipped, isBroken, placed} from "./toy.js";
import {fillTiles, tile} from "./zukan.js";

const TURNS = 10, MINI = 92, MIN_GAMES = 20, MATES = 12, BAR = 54;
const KINDS = ["ranked", "room"];

/** 出してから砕けるまで。1ターンの順は「攻撃 → 反転(選んだとき) → 砂が1粒落ちる」。出したターンは反転できず、疾走が無ければ攻撃もできない。 */
export function lifeOf(card, flips) {
  const rows = [];
  let state = placed(card);
  for (let turn = 0; turn < TURNS && !isBroken(state); turn++) {
    const canFlip = turn > 0 && state.attack > 0;
    rows.push({...state, hit: turn > 0 || card.quick ? state.attack : 0, canFlip});
    if (canFlip && flips.has(turn)) state = flipped(state);
    state = fallen(state);
  }
  return {rows, broken: isBroken(state), total: rows.reduce((sum, row) => sum + row.hit, 0)};
}

function lifeSection(card) {
  const flips = new Set(), plain = lifeOf(card, flips).total;
  const box = html(`<section><h2>この器の一生</h2><p class="hint">${fold("毎ターン相手のHPを攻撃しつづけたときに与えるダメージ。反転は、攻撃したあとにする。効果と、受けるダメージは数えない。")}</p><ol class="life"></ol><p class="sum" aria-live="polite"></p></section>`);
  const list = box.querySelector("ol"), sum = box.querySelector(".sum");
  const render = async () => {
    const {rows, broken, total} = lifeOf(card, flips), top = Math.max(...rows.map((row) => row.hit), 1);
    list.replaceChildren(...rows.map((row, turn) => html(`<li><div class="hitbar"><span>${row.hit || ""}</span><i style="height:${row.hit / top * BAR}px"></i></div><canvas></canvas>
      <span class="now"><i class="atk">${row.attack}</i><i class="hp">${row.health}</i></span>
      ${row.canFlip ? `<button data-turn="${turn}" aria-pressed="${flips.has(turn)}">反転する</button>` : `<span class="first">${turn ? "" : "出した番"}</span>`}</li>`)));
    if (broken) list.append(html('<li><span class="broke">砕ける</span></li>'));
    sum.innerHTML = `${rows.length}ターンで<b>${total}</b>ダメージ${flips.size ? `(反転しなければ${plain})` : ""}`;
    for (const [i, canvas] of [...list.querySelectorAll("canvas")].entries()) (await vessel(card, canvas, MINI))(rows[i]);
  };
  list.addEventListener("click", (event) => {
    const button = event.target.closest("button[data-turn]");
    if (!button) return;
    const turn = +button.dataset.turn, left = list.scrollLeft;
    flips.has(turn) ? flips.delete(turn) : flips.add(turn);
    // 前の反転で寿命が縮み、もう来なくなったターンの印は外す
    for (const later of flips) if (later > turn && !lifeOf(card, flips).rows[later]?.canFlip) flips.delete(later);
    render().then(() => list.querySelector(`[data-turn="${turn}"]`)?.focus({preventScroll: true}));
    list.scrollLeft = left;
  });
  return {box, render};
}

async function playedSection(card) {
  const stats = await readPublicStats("wiki_all").catch(() => null);
  const rows = KINDS.map((kind) => stats?.kinds?.[kind]?.cards?.[card.id]).filter(Boolean);
  const games = rows.reduce((sum, row) => sum + row.g, 0), wins = rows.reduce((sum, row) => sum + row.w, 0);
  if (games < MIN_GAMES) return null;
  const rate = Math.round(wins / games * 100);
  return html(`<section><h2>みんなの対局で</h2><p class="used"><span>${games}回使われて${wins}勝</span><span class="groove"><i style="width:${rate}%"></i></span><span>${rate}%</span></p><p class="hint">${fold("このカードを入れたデッキが勝った割合。カードの強さそのものではない。")}</p></section>`);
}

export function cardPage(root, card) {
  const p = paletteOf(card), stage = cardStage(root, card), ground = html('<div class="ground"><canvas class="bg" aria-hidden="true"></canvas></div>');
  root.append(ground);
  if (!card.is_spell && !card.cannot_attack) {
    const {box, render} = lifeSection(card);
    ground.append(box);
    stage.ready.then(render);
  }
  const era = eraOf(card), mates = cardsIn(era).filter((other) => other !== card).slice(0, MATES);
  const others = html(`<section><h2>${fold(`${era.name}のほかのカード`)}</h2><ul class="shelf">${mates.map(tile).join("")}</ul></section>`);
  if (mates.length) {
    ground.append(others);
    stage.ready.then(() => fillTiles(others.querySelectorAll("li"), p));
  }
  playedSection(card).then((played) => { if (played && ground.isConnected) mates.length ? others.before(played) : ground.append(played); });
  const sized = new ResizeObserver(() => drawLayer(ground.querySelector(".bg"), ground.clientWidth, ground.clientHeight, p, 3, 44));
  sized.observe(ground);
  onLeave(() => sized.disconnect());
}
