/**
 * カードの詳細の絵(GameDesign.md 26章 / Architecture.md 10.14節)。Discord の `/card`・カードスポットライトと、攻略サイトの埋め込みが使う。
 * カードごとに1枚に決まるので、`tools/build_card_art.py` が全カードぶんを先に描いておく。
 */

const {createCanvas, loadImage} = require("@napi-rs/canvas");
const {paintScene} = require("./sand_scene");
const {
  WIDTH, HEIGHT, TITLE, WHITE, GOTHIC, MINCHO,
  paletteFrom, css, plantVessel, carveMark, write, costGem,
} = require("./share_canvas");

const WEBP_QUALITY = 82;

// 器は低い所に立て、文は右の高い砂丘に書く。砂術は一面の砂に模様を彫る。
const UNIT_POSE = {
  disc: [292, 288], r: 238, horizon: 430,
  dunes: [[560, 330, 0.16, 0.24], [70, 372, 0.1, 0.12], [1030, 168, 0.1, 0.16]],
  crest: [[-60, 486], [250, 492], [440, 430], [640, 226], [880, 190], [1270, 212]],
};
const SPELL_POSE = {
  disc: [360, 172], r: 150, horizon: 300,
  dunes: [[560, 150, 0.12, 0.2], [90, 182, 0.1, 0.12], [1030, 160, 0.1, 0.16]],
  crest: [[-60, 200], [230, 186], [560, 214], [880, 190], [1270, 212]],
};
const VESSEL = {x: 292, y: 556, tall: 504};
const MARK = {x: 292, y: 596, size: 430};
const COST = {x: 78, y: 82, size: 104};
const STAT = {dx: 196, y: 524, r: 47, rim: 1.1};
const CAPTION = {y: 606, size: 25};
const NAME = {x: 640, middle: 98, size: 104, max: 520, min: 50};
const FLAVOR = {y: 362, size: 38, min: 22};
// 文字の下端の線から、数字や大きな字の中央までの高さ(字の大きさに対する比)。
const HALF_LETTER = 0.36;

// 文を書く砂の上。
const AREA = {x: 642, top: 232, bottom: 566, width: 520, sink: 0.34, sinkMax: 70};
const WHEN = {size: 31, pitch: 1.42};
const WHAT = {size: 47, pitch: 1.36};
const BLOCK_GAP = 22;
const FIT = {step: 0.03, min: 0.6};
// かっこの補足は小さく、数字は大きく書く。
const NOTE_SHARE = 0.78;
const DIGIT_SHARE = 1.3;
const FOLD = "|";
const RUNS = /[0-9+-]+|[^0-9+-]+/g;
const DIGIT = /^[0-9+-]/;
const WRAP_STEPS = 20;

const ruler = createCanvas(1, 1).getContext("2d");

/**
 * @param {{name: string, cost: number, is_spell: boolean, attack: number, health: number, flavor: string,
 *   text: string[][], palette: Object<string, string>}} card text は段落 [いつ, 何が起こる] の列。「|」は折り返してよい所
 * @param {Image} art 器の絵。砂術は紋章の白い影
 * @param {{attack: string, health: string}} colors 数字の丸の色
 * @return {{image: Buffer, fits: boolean}} WebP画像と、文が砂の上に収まったか
 */
function renderCard(card, art, colors) {
  const p = paletteFrom(card.palette), canvas = createCanvas(WIDTH, HEIGHT), ctx = canvas.getContext("2d");
  ctx.drawImage(paintScene(WIDTH, HEIGHT, p, card.is_spell ? SPELL_POSE : UNIT_POSE), 0, 0);
  if (card.is_spell) {
    carveMark(ctx, p, art, MARK.x, MARK.y, MARK.size);
    caption(ctx, p, "砂術", MARK.x);
  } else {
    plantVessel(ctx, p, art, VESSEL.x, VESSEL.y, VESSEL.tall);
    stat(ctx, p, VESSEL.x - STAT.dx, card.attack, colors.attack, "攻撃力");
    stat(ctx, p, VESSEL.x + STAT.dx, card.health, colors.health, "体力");
  }
  costGem(ctx, COST.x, COST.y, COST.size, card.cost);
  drawName(ctx, p, card.name);
  const fits = drawText(ctx, p, card);
  write(ctx, TITLE, WIDTH - 36, HEIGHT - 24, {size: 22, color: css(p.ink), align: "right"});
  return {image: canvas.toBuffer("image/webp", WEBP_QUALITY), fits};
}

const caption = (ctx, p, text, x) => write(ctx, text, x, CAPTION.y, {size: CAPTION.size, color: css(p.ink), align: "center"});

function stat(ctx, p, x, value, color, label) {
  for (const [fill, r] of [[css(p.plate_low), STAT.r * STAT.rim], [color, STAT.r]]) {
    ctx.fillStyle = fill;
    ctx.beginPath();
    ctx.arc(x, STAT.y, r, 0, Math.PI * 2);
    ctx.fill();
  }
  const size = STAT.r * 1.2;
  write(ctx, String(value), x, STAT.y + size * HALF_LETTER, {size, color: WHITE, align: "center"});
  caption(ctx, p, label, x);
}

function drawName(ctx, p, name) {
  ruler.font = `${NAME.size}px "${MINCHO}"`;
  const size = Math.max(Math.min(NAME.size, NAME.size * NAME.max / ruler.measureText(name).width), NAME.min);
  write(ctx, name, NAME.x, NAME.middle + size * HALF_LETTER, {size, color: css(p.text), family: MINCHO});
}

/** 効果の無いカードには、代わりにフレーバーテキストを書く。 */
function drawText(ctx, p, card) {
  if (!card.text.length) {
    write(ctx, card.flavor, AREA.x, FLAVOR.y, {size: FLAVOR.size, min: FLAVOR.min, max: AREA.width, color: css(p.ink_soft), family: MINCHO});
    return true;
  }
  const room = AREA.bottom - AREA.top, fits = (laid) => laid.tall <= room && laid.wide <= AREA.width;
  let fit = 1, laid = layOut(card.text, fit);
  while (!fits(laid) && fit > FIT.min) laid = layOut(card.text, fit -= FIT.step);
  const top = AREA.top + Math.min((room - laid.tall) * AREA.sink, AREA.sinkMax);
  for (const {text, size, y, isWhen} of laid.rows) {
    let x = AREA.x;
    for (const run of isWhen ? [text] : text.match(RUNS)) {
      x += write(ctx, run, x, top + y, {size: isWhen ? size : runSize(run, size), color: css(isWhen ? p.ink_soft : p.ink)});
    }
  }
  return fits(laid);
}

const runSize = (run, size) => (DIGIT.test(run) ? size * DIGIT_SHARE : size);

function rowWidth(text, size) {
  return text.match(RUNS).reduce((sum, run) => {
    ruler.font = `${runSize(run, size)}px "${GOTHIC}"`;
    return sum + ruler.measureText(run).width;
  }, 0);
}

/** 段落の並びを、fit 倍の字の大きさで行に分ける。 */
function layOut(blocks, fit) {
  const rows = [];
  let y = 0;
  const add = (text, size, pitch, isWhen) => { y += size * pitch; rows.push({text, size, y, isWhen}); };
  blocks.forEach(([when, what], index) => {
    if (index) y += BLOCK_GAP * fit;
    if (when) add(when, WHEN.size * fit, WHEN.pitch, true);
    let inNote = false;
    for (const line of wrap(what, WHAT.size * fit)) {
      inNote ||= line.startsWith("(");
      add(line, WHAT.size * fit * (inNote ? NOTE_SHARE : 1), WHAT.pitch, false);
      inNote &&= !line.endsWith(")");
    }
  });
  return {rows, tall: y, wide: Math.max(...rows.map((row) => rowWidth(row.text, row.size)))};
}

/** ゲームの札(CardFaceType)と同じ折り方。行を増やさない範囲で、いちばん長い行が最も短くなる所を選ぶ。 */
function wrap(text, size) {
  const parts = text.split(FOLD);
  let best = pack(parts, AREA.width, size);
  for (let step = WRAP_STEPS - 1; step > 0; step--) {
    const lines = pack(parts, AREA.width * step / WRAP_STEPS, size);
    if (lines.length > best.length) break;
    best = lines;
  }
  return best;
}

function pack(parts, room, size) {
  const lines = [];
  let line = "";
  for (const part of parts) {
    if (line && (part.startsWith("(") || rowWidth(line + part, size) > room)) {
      lines.push(line);
      line = "";
    }
    line += part;
  }
  return [...lines, line];
}

module.exports = {renderCard, loadImage};
