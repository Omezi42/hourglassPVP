/**
 * デッキの画像(GameDesign.md 32章 / Architecture.md 10.21節)。共有リンクの埋め込みと Discord `/deck`・#デッキ紹介 が使う。
 * 組み合わせが無数にあり事前に作れないため、`@napi-rs/canvas` でその都度描く。
 */

const {createCanvas} = require("@napi-rs/canvas");
const {paintScene} = require("./sand_scene");
const {
  WIDTH, HEIGHT, TITLE, JPEG_QUALITY, WHITE, BASE_CARD,
  paletteOf, css, loadArt, mainVessels, plantVessel, carveMark, titleFamily, write, costGem,
} = require("./share_canvas");

const POSE = {
  disc: [968, 214], r: 196, horizon: 250,
  dunes: [[820, 120, 0.15, 0.3], [460, 176, 0.1, 0.12], [1160, 150, 0.1, 0.2]],
  crest: [[-60, 214], [300, 196], [700, 222], [980, 262], [1270, 236]],
};
const FACE = {x: 990, y: 574, tall: 440};
const NAME = {x: 56, y: 114, size: 88, max: 660, min: 34};
const FACTS = {x: 58, y: 167, size: 28, codeSize: 34, gap: 24};

// カードを並べる砂の上。
const AREA = {x: 30, y: 226, width: 796, height: 392};
const MAX_COLUMNS = 10;
const MAX_TALL = 230;
const LABEL_SPACE = 28;
const ROW_GAP = 26;
const LABEL = {min: 13, max: 22, squeeze: 0.72};

/**
 * @param {Array<{id: string, display_name: string, cost: number, is_spell: boolean, pool_index: number}>} cards
 *   コスト順に並べ済みの30枚(重複あり)
 * @param {{name?: string, code?: string}} options
 * @return {Promise<Buffer>} JPEG画像
 */
async function renderDeckSheet(cards, options = {}) {
  const entries = groupByCard(cards), face = mainVessels(cards, 1)[0], p = paletteOf(face ? face.id : BASE_CARD);
  const arts = await Promise.all(entries.map((entry) => loadArt(entry.card.id)));
  const canvas = createCanvas(WIDTH, HEIGHT), ctx = canvas.getContext("2d");
  ctx.drawImage(paintScene(WIDTH, HEIGHT, p, POSE), 0, 0);
  drawHeading(ctx, p, options.name || "デッキ", options.code || "", cards.length);
  drawCards(ctx, p, entries, arts);
  if (face) plantVessel(ctx, p, arts[entries.findIndex((entry) => entry.card.id === face.id)], FACE.x, FACE.y, FACE.tall);
  write(ctx, TITLE, WIDTH - 36, HEIGHT - 24, {size: 22, color: css(p.ink), align: "right"});
  return canvas.toBuffer("image/jpeg", JPEG_QUALITY);
}

/** 並び順を保ったまま、同じカードを1マスへまとめる。 */
function groupByCard(cards) {
  const byId = new Map();
  for (const card of cards) {
    const entry = byId.get(card.id) || {card, count: 0};
    entry.count += 1;
    byId.set(card.id, entry);
  }
  return [...byId.values()];
}

function drawHeading(ctx, p, name, code, total) {
  write(ctx, name, NAME.x, NAME.y, {size: NAME.size, max: NAME.max, min: NAME.min, color: css(p.text), family: titleFamily(name)});
  const soft = {size: FACTS.size, color: css(p.soft)};
  let x = FACTS.x + write(ctx, `${total}枚`, FACTS.x, FACTS.y, soft) + FACTS.gap;
  if (!code) return;
  x += write(ctx, "デッキコード", x, FACTS.y, soft) + FACTS.gap / 2;
  write(ctx, code, x, FACTS.y, {size: FACTS.codeSize, color: css(p.text)});
}

/** 器が最も大きくなる列数を選ぶ。 */
function gridLayout(count) {
  let best = null;
  for (let columns = 2; columns <= MAX_COLUMNS; columns++) {
    const rows = Math.ceil(count / columns), width = AREA.width / columns, height = AREA.height / rows;
    const tall = Math.min(width / 0.9, height - LABEL_SPACE - 10, MAX_TALL);
    if (!best || tall > best.tall) best = {columns, rows, width, height, tall};
  }
  best.height = Math.min(best.height, best.tall + LABEL_SPACE + ROW_GAP);
  return best;
}

/** 印は隣の器に隠れないよう、全部の器のあとに重ねる。 */
function drawCards(ctx, p, entries, arts) {
  const {columns, rows, width, height, tall} = gridLayout(entries.length);
  const top = AREA.y + (AREA.height - height * rows) * 0.4 + tall + 6;
  const spots = entries.map((entry, index) => ({
    ...entry, art: arts[index], x: AREA.x + width * (index % columns + 0.5), y: top + height * Math.floor(index / columns),
  }));
  for (const {card, art, x, y} of spots) {
    if (card.is_spell) carveMark(ctx, p, art, x, y - 4, tall * 0.8);
    else plantVessel(ctx, p, art, x, y, tall);
  }
  const labelSize = Math.min(Math.max(tall * 0.17, 15), LABEL.max);
  for (const {card, count, x, y} of spots) {
    costGem(ctx, x - tall * 0.42, y - tall * 0.84, Math.max(tall * 0.27, 27), card.cost);
    if (count > 1) countBadge(ctx, p, x + tall * 0.36, y, Math.max(tall * 0.29, 27), count);
    write(ctx, card.display_name, x, y + 5 + labelSize, {size: labelSize, min: LABEL.min, squeeze: LABEL.squeeze, max: width - 4, color: css(p.ink), align: "center"});
  }
}

function countBadge(ctx, p, x, bottom, size, count) {
  const y = bottom - size / 2, label = `×${count}`, letter = size * (label.length > 2 ? 0.46 : 0.56);
  ctx.fillStyle = css(p.ink);
  ctx.beginPath();
  ctx.arc(x, y, size / 2, 0, Math.PI * 2);
  ctx.fill();
  write(ctx, label, x, y + letter * 0.36, {size: letter, color: WHITE, align: "center"});
}

module.exports = {renderDeckSheet};
