// 今日の1問: ゲームと同じ問題の、最初の1手だけを選ぶ(GameDesign.md 32章「今日の1問」)。
// 盤面も結果も export_wiki_data.gd が書き出したものを出すだけで、ここではルールを計算しない。
import {FOOT, drawScene, lerp, vessel} from "./engine.js";
import {BY_ID, dayKey, paletteOf} from "./data.js";
import {ease, esc, fold, html, narrow, run} from "./dom.js";
import {effectHtml, layout, spread, standTop} from "./stage.js";
import {badge, pop} from "./toy.js";

const GAME_URL = "https://unityroom.com/games/sunadokei_arena";
const SIDES = ["foe", "own"], BADGE = 34;
const loaded = new Map();

export function loadTome() {
  const day = dayKey();
  if (!loaded.has(day)) loaded.set(day, fetch(`/data/tome/${day}.json`).then((response) => response.json()));
  return loaded.get(day);
}

export async function tomePage(root, today) {
  const tome = await loadTome(), p = paletteOf(today);
  const hand = tome.hand.length ? `手札は${tome.hand.map((id) => BY_ID[id].display_name).join("と")}` : "手札なし";
  const held = [`マナ${tome.mana}`, tome.flip_rights ? `反転権${tome.flip_rights}回` : "", hand].filter(Boolean);
  const guard = tome.foe.some((unit) => unit?.guard) ? "守護の砂時計が立っているあいだ、ほかは攻撃できない。" : "";
  const board = html(`<section class="board"><canvas class="scene" aria-hidden="true"></canvas><p class="foehp">相手のHP<br><b>${tome.foe_hp}</b></p></section>`);
  const ask = html(`<section class="ask"><div><div><h1>この手番で仕留める。<br>最初の一手は</h1>
    <p class="held">${held.map((text) => `<span>${esc(text)}</span>`).join("")}</p>
    <p>${fold(`${guard}砂時計を攻撃すると、互いに相手の攻撃力ぶんのダメージを受ける。`)}</p>
    <dl class="notes">${tome.notes.map((id) => `<div><dt><a href="/c/${id}">${esc(BY_ID[id].display_name)}</a></dt><dd>${effectHtml(BY_ID[id])}</dd></div>`).join("")}</dl></div>
    <div><div class="moves">${tome.moves.map((move, i) => `<button data-at="${i}">${esc(move.text)}</button>`).join("")}</div><p class="verdict" aria-live="polite"></p></div></div></section>`);
  root.append(board, ask);

  // ---- 盤面 ----
  const units = {foe: [], own: []}, hp = board.querySelector(".foehp b");
  let size, row;
  function stand(side, slot, unit) {
    const card = BY_ID[unit.id], width = spread(size), node = html(`<div class="unit ${side}"><canvas></canvas><b>${esc(card.display_name)}</b></div>`);
    const foot = size * FOOT / 560, made = {...unit, card, node, draw: null};
    node.style.width = `${width}px`;
    if (unit.guard) { const ring = html('<i class="ring"></i>'); ring.style.top = `${foot - 16}px`; node.prepend(ring); }
    made.atk = badge("atk", BADGE, width * 0.17, foot - 24); made.hp = badge("hp", BADGE, width * 0.83, foot - 24);
    node.append(made.atk, made.hp);
    units[side][slot] = made;
    board.append(node);
    number(made);
    made.ready = vessel(card, node.querySelector("canvas"), size).then((draw) => { made.draw = draw; draw({health: made.h, attack: made.a}); });
    return made;
  }
  function number(unit) { unit.atk.textContent = unit.a; unit.hp.textContent = unit.h; }
  /** 列の中の駒を、真ん中へ寄せて並べる。 */
  function lineUp() {
    for (const side of SIDES) {
      const here = units[side].filter(Boolean), step = Math.min(row.gap, row.width / here.length);
      here.forEach((unit, i) => {
        unit.node.style.left = `${row.width / 2 + row.left + (i - (here.length - 1) / 2) * step - spread(size) / 2}px`;
        unit.node.style.top = `${standTop(row[side], size)}px`;
      });
    }
  }
  function reset() {
    for (const side of SIDES) {
      units[side].forEach((unit) => unit?.node.remove());
      units[side] = Array(tome[side].length).fill(null);
      tome[side].forEach((unit, slot) => { if (unit) stand(side, slot, unit); });
    }
    hp.textContent = tome.foe_hp;
    lineUp();
  }
  layout(board, () => (narrow() ? 580 : 610), (width, height, scene) => {
    const split = height * 0.5, small = narrow(), most = Math.max(...SIDES.map((side) => tome[side].filter(Boolean).length)) + 1;
    row = {width: Math.min(width - 24, 1240), gap: small ? 168 : 230, foe: split - 24, own: height - 66};
    row.left = (width - row.width) / 2;
    size = Math.min(small ? 150 : 178, row.width / most / 1.13);
    drawScene(scene, width, height, p, {disc: [0, 0], r: 0, horizon: height * 0.3, scale: 1, dunes: [[width * 0.7, 74, 0.14, 0.2], [width * 0.25, 92, 0.16, 0.12], [width * 0.95, 104, 0.1, 0.2]],
      fronts: [{cold: true, top: height * 0.27, bottom: height * 0.62, seed: 4, drift: [[width * 0.5, 14, width * 0.3]]}, {top: split + 30, bottom: height * 1.05, seed: 9, drift: [[width * 0.1, 30, width * 0.3], [width * 0.95, 26, width * 0.24]]}]});
    reset();
  });

  // ---- 1手 ----
  async function change(unit, to) {
    const {h, a} = unit, turned = to.h === a && to.a === h && h !== a;
    if (turned) await run(520, (t) => { const at = ease(t); unit.draw(at < 0.5 ? {health: h, attack: a, turn: Math.PI * at} : {health: to.h, attack: to.a, turn: Math.PI * (at - 1)}); });
    else await run(420, (t) => unit.draw({health: lerp(h, to.h, t), attack: lerp(a, to.a, t)}));
    Object.assign(unit, to);
    number(unit); pop(unit.atk); pop(unit.hp);
  }
  async function shatter(unit) {
    unit.atk.hidden = unit.hp.hidden = true;
    await run(700, (t) => unit.draw({health: 0, attack: unit.a, crumble: Math.max(t, 0.001)}));
    unit.node.remove();
  }
  async function play(after) {
    const moves = [];
    for (const side of SIDES) after[side].forEach((to, slot) => {
      const unit = units[side][slot];
      if (unit && to?.id === unit.id) { if (to.h !== unit.h || to.a !== unit.a) moves.push(change(unit, to)); return; }
      if (unit) { units[side][slot] = null; moves.push(shatter(unit)); }
      if (to) { const made = stand(side, slot, to); made.node.classList.add("rise"); moves.push(made.ready); }
    });
    if (after.foe_hp !== tome.foe_hp) { hp.textContent = after.foe_hp; pop(hp); }
    lineUp();
    await Promise.all(moves);
  }

  const verdict = ask.querySelector(".verdict"), buttons = [...ask.querySelectorAll(".moves button")];
  let busy = false, touched = false;
  ask.querySelector(".moves").addEventListener("click", async (event) => {
    const button = event.target.closest("button");
    if (!button || busy) return;
    busy = true;
    verdict.textContent = "";
    if (touched) reset();
    touched = true;
    await Promise.all(SIDES.flatMap((side) => units[side].filter(Boolean).map((unit) => unit.ready)));
    if (narrow()) board.scrollIntoView({behavior: "smooth"});
    const move = tome.moves[+button.dataset.at], right = +button.dataset.at === tome.answer;
    await play(move.after);
    button.classList.add(right ? "right" : "wrong");
    button.disabled = true;
    if (right) {
      const only = tome.good_first === 1 ? "これだけ" : `${tome.good_first}通り`;
      verdict.innerHTML = fold(`正解。${tome.first}通りある初手のうち、勝ちにつながるのは${only}。残り${tome.steps - 1}手はゲームで。`);
      buttons.forEach((other) => { other.disabled = true; });
      verdict.after(html(`<a class="key" href="${GAME_URL}" target="_blank" rel="noopener">続きをゲームで解く</a>`));
    } else verdict.innerHTML = fold(`この手からは、どう指しても相手のHPが${move.left}残る。`);
    busy = false;
  });
}
