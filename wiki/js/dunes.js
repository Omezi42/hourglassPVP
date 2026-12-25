// 数字が形になる砂丘と、残りのページの共通の部品(Architecture.md 10.21節「数字が形になる砂丘」)。
import {drawLayer, drawOnce, drawScene, drawStamp, loadImage, markUrl} from "./engine.js";
import {BY_ID, compareByCost, formOf} from "./data.js";
import {ease, esc, fold, html, named, narrow, onLeave, run} from "./dom.js";
import {layout, poseOf, spread, standTop} from "./stage.js";

const PATIENCE_MS = 400, RISE_MS = 420;
const RESTING_SHARE = 0.4; // 数字を添えない器の、落ちた砂の割合
const STAMP_SHARE = 0.62, CHIP_OVER = 1.12, SOIL = 7, NEAR = "600px 0px", LIP = 44;
export const UNREADABLE = "読み込めませんでした。少し待ってから開き直してください";

// ---- 言葉 ----
export const percent = (part, whole, digits = 0) => (whole > 0 ? `${(part / whole * 100).toFixed(digits)}%` : "—");
/** 日時。今年でなければ年も添える。 */
export function when(seconds) {
  const date = new Date(seconds * 1000), zone = {timeZone: "Asia/Tokyo"}, year = (d) => d.toLocaleString("ja-JP", {...zone, year: "numeric"});
  return date.toLocaleString("ja-JP", {...zone, month: "numeric", day: "numeric", hour: "numeric", minute: "2-digit", ...(year(date) === year(new Date()) ? {} : {year: "numeric"})});
}
/** デッキを1つの器で表すときのカード: いちばんコストの高い砂時計。砂時計が無ければ undefined。 */
export const leaderOf = (ids) => ids.map((id) => BY_ID[id]).filter((card) => card && !card.is_spell).sort((a, b) => b.cost - a.cost || compareByCost(a, b))[0];

// ---- 砂丘 ----
/** 値(0〜1)の並びから、頂が値の高さになる稜線を作る。feet は両端の点、dip は谷の深さ(低いほうの頂に対する割合)。 */
export function ridge(xs, values, base, full, feet, dip = 0.8) {
  const peaks = xs.map((x, i) => [x, base - full * values[i]]), crest = [feet[0]];
  peaks.forEach((peak, i) => {
    crest.push(peak);
    const next = peaks[i + 1];
    if (next) crest.push([(peak[0] + next[0]) / 2, base - full * Math.min(values[i], values[i + 1]) * dip]);
  });
  crest.push(feet[1]);
  return {peaks, crest};
}
/** 手前の砂だけを描く。空とのあいだに、旗や点線を挟めるように別の canvas にする。 */
export function drawRidge(canvas, width, height, p, pose, crest) {
  const top = Math.min(...crest.map(([, y]) => y)) + 40;
  drawScene(canvas, width, height, p, {...pose, bare: true, fronts: [{top, bottom: height * 1.1, seed: 2, drift: [], crest}]});
}
/** 平らな砂から盛り上がる。 */
export const riseRidge = (canvas, width, height, p, pose, crest, base) => run(RISE_MS, (t) => drawRidge(canvas, width, height, p, pose, crest.map(([x, y]) => [x, base + (y - base) * ease(t)])));

/** 砂が半分ほど落ちた姿。 */
const resting = (card) => { const attack = Math.round(card.total_sand * RESTING_SHARE); return {health: card.total_sand - attack, attack}; };
const stamp = async (canvas, card, size, p) => drawStamp(canvas, await loadImage(markUrl(await formOf(card), "#fff")), size, p);

/** 頂に器(砂術は彫った印)を1つ立てる。x, y は足元。 */
export async function plant(box, card, x, y, tall, p) {
  const canvas = html('<canvas class="planted" aria-hidden="true"></canvas>');
  box.append(canvas);
  if (card.is_spell) {
    const size = tall * STAMP_SHARE;
    canvas.style.left = `${x - size / 2}px`;
    canvas.style.top = `${y + SOIL}px`;
    await stamp(canvas, card, size, p);
  } else {
    canvas.style.left = `${x - spread(tall) / 2}px`;
    canvas.style.top = `${standTop(y + SOIL, tall)}px`;
    await drawOnce(card, canvas, tall, resting(card));
  }
}

// ---- 小さな器 ----
export const chip = (card) => (card ? `<canvas data-id="${card.id}" width="1" height="1" aria-hidden="true"></canvas>` : "<span></span>");
let drawing = Promise.resolve();
const drawn = new Map();
async function paintChip(card, tall, p) {
  const canvas = document.createElement("canvas");
  if (card.is_spell) await stamp(canvas, card, tall * 0.8, p);
  else await drawOnce(card, canvas, tall, resting(card));
  return canvas;
}
/** 表の中の器を、画面に近づいた行から描く。同じカードは1度だけ描いて写す。 */
export function fillChips(root, tall, p) {
  const copy = async (canvas) => {
    const card = BY_ID[canvas.dataset.id], key = `${card.id}|${tall}`;
    if (!drawn.has(key)) drawn.set(key, paintChip(card, tall, p));
    const made = await drawn.get(key);
    canvas.width = made.width; canvas.height = made.height;
    canvas.style.width = made.style.width; canvas.style.height = made.style.height;
    canvas.getContext("2d").drawImage(made, 0, 0);
  };
  const watch = new IntersectionObserver((entries) => {
    for (const {target, isIntersecting} of entries) {
      if (!isIntersecting) continue;
      watch.unobserve(target);
      drawing = drawing.then(() => (target.isConnected ? copy(target) : null)).catch(() => {});
    }
  }, {rootMargin: NEAR});
  for (const canvas of root.querySelectorAll("canvas[data-id]:not([style])")) {
    // 描く前から場所を取り、あとから高さが変わらないようにする
    canvas.style.width = `${spread(tall)}px`; canvas.style.height = `${tall * CHIP_OVER}px`;
    watch.observe(canvas);
  }
  onLeave(() => { watch.disconnect(); drawn.clear(); });
}

// ---- 砂の上の部分 ----
/** 中身の高さが変わるたびに、後ろの砂を描き直す。 */
export function ground(root, p, seed = 3) {
  const box = html('<div class="ground pages"><canvas class="bg" aria-hidden="true"></canvas></div>');
  root.append(box);
  const sized = new ResizeObserver(() => drawLayer(box.querySelector(".bg"), box.clientWidth, box.clientHeight, p, seed, LIP));
  sized.observe(box);
  onLeave(() => sized.disconnect());
  return box;
}
/** 黒い板に並べる数字。[見出し, 値のHTML, 添える字] の列。 */
export const facts = (list) => `<dl class="facts">${list.map(([name, value, sub]) => `<div><dt>${name}</dt><dd>${value}</dd>${sub ? `<dd class="sub">${sub}</dd>` : ""}</div>`).join("")}</dl>`;
export const amount = (value, unit) => `${value}<small>${unit}</small>`;
export const share = (part, whole, digits = 0) => (whole > 0 ? amount((part / whole * 100).toFixed(digits), "%") : "—");
/** 決着の内訳を、長さで比べる帯にする。[名前, 局数] の列。 */
export const ends = (list) => `<span class="ends">${list.map(([name, count], i) => (count ? `<span class="e${i}" style="flex:${count}"><i></i>${name} ${count}</span>` : "")).join("")}</span>`;

/** 50%を真ん中に、勝ち越しは右、負け越しは左へ伸びる帯。 */
function lean(rate) {
  const less = rate < 0.5;
  return `<span class="lean"><i class="${less ? "less" : ""}" style="${less ? "right" : "left"}:50%;width:${Math.abs(rate - 0.5) * 100}%"></i></span>`;
}
/** 勝率の表の1行。card があれば器を添えてカードのページへ、part は採用率。 */
export function rateRow({card, name, count, part = "", wins, decided, faint = false}) {
  const cells = `${card ? chip(card) : ""}${card ? named(name) : `<b>${fold(name)}</b>`}<span class="n">${count}</span>${part ? `<span class="n part">${part}</span>` : ""}${lean(decided ? wins / decided : 0.5)}<strong>${percent(wins, decided)}</strong>`;
  return `<li${faint ? ' class="faint"' : ""}>${card ? `<a href="/c/${card.id}">${cells}</a>` : `<span>${cells}</span>`}</li>`;
}
/** 長い表は先頭だけを出し、残りは押したら並べる。added は、行を足すたびに呼ぶ。 */
export function unroll(list, rows, shown, unit, added = () => {}) {
  list.innerHTML = rows.slice(0, shown).join("");
  added();
  if (rows.length <= shown) return;
  const button = html(`<button class="key quiet">残り${rows.length - shown}${unit}も見る</button>`);
  button.addEventListener("click", () => {
    list.insertAdjacentHTML("beforeend", rows.slice(shown).join(""));
    list.children[shown].querySelector("a")?.focus({preventScroll: true});
    button.remove();
    added();
  });
  list.after(button);
}

// ---- 待つ・断る ----
/** 空と砂だけの舞台に、題名と1行を出す。 */
export function notice(root, p, title, text) {
  const stage = html(`<section class="stage"><canvas class="scene" aria-hidden="true"></canvas><div class="head"><h1>${fold(title)}</h1><p role="status">${fold(text)}</p></div></section>`);
  root.replaceChildren(stage);
  layout(stage, () => (narrow() ? 640 : 620), (width, height, scene) => {
    const small = narrow(), pose = poseOf(width, height), ground = height - 150;
    drawScene(scene, width, height, p, {...pose, disc: [width * (small ? 0.6 : 0.74), ground - pose.r * 0.8], horizon: ground, dunes: pose.dunes.map(([x, y, a, b]) => [x, y - pose.ground + ground, a, b]),
      fronts: [{top: ground, bottom: height * 1.1, seed: 2, drift: [[width * 1.02, 54, width * 0.24]]}]});
  });
}
/** 読み終わるのを待つ。長引いたときだけ、そう出す。 */
export async function waitFor(root, p, title, work) {
  const slow = setTimeout(() => notice(root, p, title, "読み込んでいます"), PATIENCE_MS);
  try { return await work; } finally { clearTimeout(slow); root.replaceChildren(); }
}

// ---- 日の舞台に欄を置くページ ----
/** 紹介とログイン。body は欄のHTML。返す show(card, name) で、日の前の器と縦書きの名前を替える。 */
export function deskStage(root, p, body, card, name = "") {
  const stage = html(`<section class="stage"><canvas class="scene" aria-hidden="true"></canvas><div class="behind"></div><div class="upright" aria-hidden="true"><h1></h1></div>${body}</section>`);
  const desk = stage.querySelector(".desk"), behind = stage.querySelector(".behind"), upright = stage.querySelector(".upright"), text = upright.querySelector("h1");
  let shown = [card, name], show = () => {};
  root.append(stage);
  layout(stage, () => (narrow() ? 800 : 640), (width, height, scene) => {
    const small = narrow(), first = poseOf(width, height);
    desk.style.left = small ? "0" : `${Math.max(width * 0.47, first.disc[0] + first.r + 190)}px`;
    desk.style.top = `${small ? first.ground + 40 : 116}px`;
    // 欄が長いときは、横長では砂を下げ、縦長では砂を欄の下まで伸ばす
    const end = desk.offsetTop + desk.offsetHeight, pose = poseOf(width, height, small ? 0 : Math.max(end + 26 - first.ground, 0));
    height = small ? end + 84 : pose.ground + 130;
    stage.style.height = `${height}px`;
    drawScene(scene, width, height, p, {...pose, fronts: [{top: pose.ground - 8, bottom: height * 1.08, seed: 2, drift: small ? [] : [[width * 1.02, 54, width * 0.24]]}]});
    show = ([one, title]) => {
      behind.replaceChildren();
      plant(behind, one, pose.disc[0], pose.ground, pose.r * 2.02, p);
      text.textContent = title;
      upright.style.left = `${pose.disc[0] + pose.r * (small ? 1.06 : 1.16)}px`;
      upright.style.top = `${small ? 100 : 116}px`;
      if (title) text.style.fontSize = `${Math.min(small ? 40 : 62, (pose.ground - 136) / (title.length * 1.07))}px`;
    };
    show(shown);
  });
  return (one, title) => { shown = [one, title]; show(shown); };
}
