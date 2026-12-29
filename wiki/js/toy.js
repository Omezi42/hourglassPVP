// 触れる砂時計(GameDesign.md 32章「トップ」)と、砂時計のルールのうちサイトが持つ3つ。
import {FOOT, clamp, vessel} from "./engine.js";
import {healthOf} from "./data.js";
import {ease, html, run, still} from "./dom.js";

// ---- ルール: 1粒落ちる・上下が入れ替わる・体力0で砕ける ----
export const placed = (card) => ({health: healthOf(card), attack: card.initial_attack});
export const fallen = ({health, attack}) => ({health: health - 1, attack: attack + 1});
export const flipped = ({health, attack}) => ({health: attack, attack: health});
export const isBroken = ({health}) => health <= 0;

export const OPENING = "上の砂が体力、下の砂が攻撃力。出したターンは反転できない。";
const FLOW_IDLE = 0.55, PULL_START = 0.02;

export function badge(kind, size, x, y) {
  const node = html(`<span class="foot ${kind}"></span>`);
  node.style.cssText = `width:${size}px;height:${size}px;left:${x - size / 2}px;top:${y}px;font-size:${size * 0.58}px`;
  return node;
}
export function pop(node) { node.classList.remove("pop"); void node.offsetWidth; node.classList.add("pop"); }

/**
 * 状態と動きを持つ器を stand へ立てる。{advance, flip, stop} を返す。下へ引いても反転する。
 * say(文) は起きたことを1行で出し、changed({broken, canFlip}) はボタンの見た目を替える。
 */
export async function makeToy(card, stand, height, say, changed = () => {}, buried = true) {
  const canvas = html("<canvas></canvas>");
  stand.append(canvas);
  const draw = await vessel(card, canvas, height, {buried});
  let state = placed(card), crumble = 0, busy = false, fresh = true, done = false, seen = true, alive = true;

  const size = Math.max(height * 0.13, 30), width = canvas.offsetWidth, top = height * FOOT / 560 - size * 0.62;
  const attack = badge("atk", size, width * 0.16, top), health = badge("hp", size, width * 0.84, top);
  stand.append(attack, health);
  const canFlip = () => !fresh && !done && !crumble;
  const refuse = () => say(fresh ? "出したターンは反転できません。先に1ターン進めてください" : "反転は1ターンに1回までです");
  const show = (jump) => {
    attack.textContent = state.attack; health.textContent = state.health;
    attack.hidden = health.hidden = crumble > 0;
    if (jump) [attack, health].forEach(pop);
    changed({broken: crumble > 0, canFlip: canFlip()});
  };
  const watch = new IntersectionObserver(([entry]) => { seen = entry.isIntersecting; });
  watch.observe(canvas);
  const idle = () => {
    if (!alive) return;
    if (seen && !busy) draw({...state, crumble, flow: isBroken(state) || crumble ? 0 : FLOW_IDLE});
    requestAnimationFrame(idle);
  };
  draw(state); show();
  if (!still) idle();

  async function shatter(reason) {
    await run(900, (t) => { crumble = Math.max(t, 0.001); draw({...state, crumble}); });
    crumble = 1;
    say(reason);
  }
  async function settle() {
    done = true;
    show(true);
    if (isBroken(state)) await shatter("攻撃力0のまま反転すると、体力が0になって砕ける。");
    else say(`上下が入れ替わった。体力${state.health}、攻撃力${state.attack}。`);
    busy = false; show();
  }
  /** from(0〜1)まで傾いた器を、反対まで回しきる。 */
  async function turnOver(from) {
    const before = state, after = flipped(state);
    busy = true;
    await run(460 * (1 - from), (t) => {
      const at = from + (1 - from) * ease(t);
      if (at >= 0.5 && state === before) { state = after; show(true); }
      draw({...state, turn: Math.PI * (at < 0.5 ? at : at - 1)});
    });
    state = after;
    draw(state);
    await settle();
  }

  const toy = {
    async advance() {
      if (busy) return;
      if (crumble) { state = placed(card); crumble = 0; fresh = true; done = false; draw(state); show(true); say(OPENING); return; }
      busy = true; fresh = done = false;
      const from = state;
      await run(620, (t) => draw({health: from.health - t, attack: from.attack + t, flow: Math.min(t * 5, 1, (1 - t) * 5 + 0.2)}));
      state = fallen(from);
      draw(state); show(true);
      if (isBroken(state)) await shatter("砂が落ちきって砕けた。");
      else say(`1粒落ちた。体力${state.health}、攻撃力${state.attack}。`);
      busy = false; show();
    },
    async flip() {
      if (busy || crumble) return;
      if (!canFlip()) { refuse(); return; }
      await turnOver(0);
    },
    stop() { alive = false; watch.disconnect(); },
  };

  // 下へ引くと回る。半分を越えて離すと反転し、戻すとやめる(ゲームと同じ操作)
  let held = null;
  stand.onpointerdown = (event) => {
    if (busy || crumble) return;
    held = {y: event.clientY, at: 0};
    stand.setPointerCapture(event.pointerId);
  };
  stand.onpointermove = (event) => {
    if (!held || !canFlip()) return;
    held.at = clamp((event.clientY - held.y) / (height * 0.5), 0, 0.98);
    if (held.at <= PULL_START && !busy) return;
    busy = true;
    draw({...(held.at < 0.5 ? state : flipped(state)), turn: Math.PI * (held.at < 0.5 ? held.at : held.at - 1)});
  };
  stand.onpointerup = stand.onpointercancel = async () => {
    if (!held) return;
    const {at} = held;
    held = null;
    if (!canFlip()) { refuse(); return; }
    if (!busy) return;
    if (at > 0.5) { await turnOver(at); return; }
    await run(160, (t) => draw({...state, turn: Math.PI * at * (1 - ease(t))}));
    busy = false;
  };
  return toy;
}
