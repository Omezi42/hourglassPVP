// 日と砂丘の舞台。トップ・カードのページ・影あてが使う。
import {FOOT, drawLayer, drawScene, drawStamp, loadImage, markUrl} from "./engine.js";
import {formOf, paletteOf} from "./data.js";
import {esc, fold, html, narrow, onLeave} from "./dom.js";
import {OPENING, makeToy} from "./toy.js";

/** 器の canvas は、影のぶん左右に余白を持つ(engine.js の vessel と同じ割合)。 */
export const spread = (height) => height * 440 / 560 * 1.44;
/** 砂の上の縁を、器の足元が隠れる高さに合わせる。 */
export const standTop = (ground, height) => ground - height * FOOT / 560;

/** 日の位置と大きさ・地平線・遠くの砂丘。down は、字が長いときに全体を下げる量。 */
export function poseOf(width, height, down = 0) {
  const small = narrow(), r = small ? Math.min(width * 0.36, 150) : Math.min(height * 0.27, width * 0.17);
  const disc = small ? [width * 0.44, 92 + r] : [Math.max(width * 0.19, r + 40), 96 + r + down], ground = disc[1] + r * 0.98;
  return {
    disc, r, ground, horizon: ground, scale: small ? 0.8 : Math.max(width / 1280, 0.9),
    dunes: [[width * 0.66, ground - 96, 0.17, 0.26], [width * 0.37, ground - 62, 0.15, 0.12], [width * 0.93, ground - 36, 0.09, 0.2]],
  };
}

/** 幅が変わるたびに組み直す。高さだけの変化(スマホの操作の帯)では組み直さない。 */
export function layout(stage, height, build) {
  let last = 0;
  const draw = () => {
    const width = stage.clientWidth;
    if (width === last || !width) return;
    last = width;
    stage.style.height = `${height()}px`;
    build(width, height(), stage.querySelector(".scene"));
  };
  const watch = new ResizeObserver(draw);
  watch.observe(stage);
  onLeave(() => watch.disconnect());
  draw();
}

const SLAB = 176, ABOUT_GAP = 22;
const NOTE = /\([^)]*\)/g;
// 図鑑の棚の幅に入らない長い文節は、その中の語の区切りでも折る
const SHELF_LETTERS = 8;
const phrase = (text) => (text.length > SHELF_LETTERS ? fold(text) : fold(text).replaceAll("<wbr>", ""));
/** 札の全文。段落は [いつ, 何が起こる] で、「|」は折り返してよい文節の切れ目。 */
export const effectHtml = (card) => card.text.map(([when, what]) =>
  `<span class="block">${when ? `<small>${fold(when)}</small>` : ""}${what.split("|").map(phrase).join("<wbr>").replace(NOTE, "<span>$&</span>")}</span>`).join("") || "効果なし";

/** そのカードの器が日の前に立つ舞台。slab(黒い板)を渡すとトップの組み方になる。`ready` は、器に触れるようになったら終わる。 */
export function cardStage(root, card, slab = null) {
  const today = slab !== null;
  const stage = html(`<section class="stage">
    <canvas class="scene" aria-hidden="true"></canvas>
    <div class="stand"${card.is_spell ? "" : ` role="img" aria-label="${esc(card.display_name)}の砂時計。下へ引くと反転する"`}></div>
    ${today ? '<canvas class="scene drift" aria-hidden="true"></canvas>' : ""}
    <div class="upright">${today ? "<small>今日のカード</small>" : ""}<h1>${esc(card.display_name)}</h1></div>
    <div class="about">
      <p class="cost">コスト<i>${card.cost}</i></p>
      <p class="effect">${effectHtml(card)}</p>
      <p class="flavor">${fold(card.flavor)}</p>
      ${card.is_spell ? "" : `<p class="say" aria-live="polite">${OPENING}</p>
      <div class="keys"><button class="key" id="advance" disabled>1ターン進める</button><button class="key" id="flip" disabled>反転する</button></div>`}
      ${today ? `<a class="word" href="/c/${card.id}">${esc(card.display_name)}のページ</a>` : ""}
    </div></section>`);
  // 空と砂丘を描いているあいだに、器の形を取り寄せておく
  formOf(card).catch(() => {});
  let ready, toy = null;
  stage.ready = new Promise((done) => { ready = done; });
  const p = paletteOf(card), stand = stage.querySelector(".stand"), upright = stage.querySelector(".upright"), about = stage.querySelector(".about");
  onLeave(() => toy?.stop());
  if (slab && !narrow()) stand.before(slab);
  // 先に置いてから組む(幅が決まらないと高さも決まらず、戻ったときの位置がずれる)
  root.append(stage);
  layout(stage, () => (narrow() ? 760 : today ? 800 : 560), (width, height, scene) => {
    const small = narrow(), {disc: [middle], r, ground} = poseOf(width, height);
    about.style.left = `${Math.max(width * 0.47, middle + r + 190)}px`;
    about.style.top = `${small ? ground + 42 : 128}px`;
    const down = small ? 0 : Math.max(about.offsetTop + about.offsetHeight + ABOUT_GAP - ground, 0), pose = poseOf(width, height, down);
    height += down;
    stage.style.height = `${height}px`;
    if (small) {
      height = about.offsetTop + about.offsetHeight + (today ? 64 : 112);
      stage.style.height = `${height}px`;
    }
    const onSlab = today && !small, sandAt = onSlab ? pose.ground + SLAB - 34 : pose.ground - 8;
    const drift = small ? [] : onSlab ? [[-40, 62, width * 0.2], [width * 1.02, 66, width * 0.18], [width * 0.52, 14, width * 0.2]] : [[width * 1.02, 54, width * 0.24]];
    const front = {top: sandAt, bottom: height * 1.08, drift, seed: 2};
    // 板は遠くの砂丘と手前の砂のあいだに立つ
    drawScene(scene, width, height, p, {...pose, fronts: onSlab ? [] : [front]});
    if (onSlab) {
      drawScene(stage.querySelector(".drift"), width, height, p, {...pose, bare: true, fronts: [front]});
      Object.assign(stage.querySelector(".slab").style, {top: `${pose.ground - 2}px`, height: `${SLAB}px`});
    }
    toy?.stop();
    stand.replaceChildren();
    const tall = pose.r * 2.02;
    stand.style.left = `${pose.disc[0] - spread(tall) / 2}px`;
    stand.style.top = `${standTop(pose.ground + (onSlab ? 6 : 8), tall)}px`;
    upright.style.left = `${pose.disc[0] + pose.r * (small ? 1.06 : 1.16)}px`;
    upright.style.top = `${small ? 100 : 116}px`;
    // 長い名前も空の中に収める
    const room = pose.ground - (small ? 112 : 136) - (today ? 106 : 0);
    upright.querySelector("h1").style.fontSize = `${Math.min(small ? 40 : 62, room / (card.display_name.length * 1.07))}px`;
    if (card.is_spell) { spellDisc(card, stand, pose, p).then(ready); return; }
    const say = stage.querySelector(".say"), advance = stage.querySelector("#advance"), flip = stage.querySelector("#flip");
    say.textContent = OPENING;
    makeToy(card, stand, tall, (text) => { say.textContent = text; }, ({broken, canFlip}) => {
      advance.textContent = broken ? "もう一度立てる" : "1ターン進める";
      flip.disabled = !canFlip;
    }, !onSlab).then((made) => {
      toy = made;
      advance.onclick = toy.advance; flip.onclick = toy.flip;
      advance.disabled = false;
      ready();
    });
  });
  return stage;
}

/** 砂術は器を持たないので、日の中の砂へ模様を彫って大きく見せる。 */
async function spellDisc(card, stand, pose, p) {
  const size = pose.r * 2, ratio = Math.min(devicePixelRatio || 1, 2);
  const canvas = html("<canvas></canvas>"), mark = document.createElement("canvas"), layer = document.createElement("canvas");
  stand.classList.add("fixed");
  stand.style.left = `${pose.disc[0] - pose.r}px`;
  stand.style.top = `${pose.disc[1] - pose.r}px`;
  stand.append(canvas);
  drawStamp(mark, await loadImage(markUrl(await formOf(card), "#fff")), size * 0.72, p);
  canvas.width = canvas.height = size * ratio;
  canvas.style.width = canvas.style.height = `${size}px`;
  drawLayer(layer, size, size + 40, p, 5, 30);
  const g = canvas.getContext("2d");
  g.scale(ratio, ratio);
  g.beginPath(); g.arc(pose.r, pose.r, pose.r - 1, 0, 7); g.clip();
  g.drawImage(layer, 0, -40, size, size + 40);
  g.drawImage(mark, size * 0.14, size * 0.14, size * 0.72, size * 0.72);
}
