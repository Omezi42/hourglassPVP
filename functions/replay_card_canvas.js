/**
 * 共有リプレイの埋め込みの画像(GameDesign.md 32章 / Architecture.md 10.21節)。
 * 砂丘の高い側が勝った人。手数は日の中に書く。
 */

const {createCanvas} = require("@napi-rs/canvas");
const {paintScene, ridgeAt} = require("./sand_scene");
const {
  WIDTH, HEIGHT, TITLE, JPEG_QUALITY, BASE_CARD,
  paletteOf, css, loadArt, mainVessels, plantVessel, titleFamily, write,
} = require("./share_canvas");

const POSE = {disc: [600, 208], r: 158, horizon: 360, dunes: [[640, 250, 0.16, 0.2], [330, 300, 0.1, 0.1], [1080, 280, 0.1, 0.2]]};
const RIDGE_Y = {win: 300, lose: 432, draw: 366};
const SIDE_X = [290, 910];
// コストの高い順に、中央・左・右。中央を最後に描いて前に出す。
const PLACES = [{dx: 0, tall: 226}, {dx: -168, tall: 172}, {dx: 168, tall: 172}];
const SOIL = 10;
const ICON = {dx: -190, y: 544, r: 46};
const LABEL_DX = -122;
const RESULTS = {
  win: {label: "勝ち", size: 56, y: 592, tone: "ink"},
  lose: {label: "負け", size: 42, y: 584, tone: "ink_soft"},
  draw: {label: "引き分け", size: 56, y: 592, tone: "ink"},
};

/**
 * @param {{players: Array<{name: string, icon: string, result: string, cards: Array}>, turns: number}} replay
 *   players は [手前(共有した人), 相手]。cards はデッキの全カード
 * @return {Promise<Buffer>} JPEG画像
 */
async function renderReplayCard({players, turns}) {
  const sides = await Promise.all(players.map(loadSide)), lead = sides[0].vessels[0];
  const p = paletteOf(lead ? lead.card.id : BASE_CARD), tops = players.map((player) => RIDGE_Y[player.result]);
  const crest = [[-60, tops[0] + 34], [SIDE_X[0], tops[0]], [WIDTH / 2, Math.max(...tops) + 10], [SIDE_X[1], tops[1]], [1260, tops[1] + 30]];
  const canvas = createCanvas(WIDTH, HEIGHT), ctx = canvas.getContext("2d");
  ctx.drawImage(paintScene(WIDTH, HEIGHT, p, {...POSE, crest}), 0, 0);
  write(ctx, `${TITLE}　リプレイ`, 36, 50, {size: 24, color: css(p.soft)});
  drawTurns(ctx, p, turns);
  players.forEach((player, index) => drawSide(ctx, p, player, sides[index], SIDE_X[index], crest));
  return canvas.toBuffer("image/jpeg", JPEG_QUALITY);
}

async function loadSide(player) {
  const cards = mainVessels(player.cards, PLACES.length);
  const [icon, ...arts] = await Promise.all([loadArt(`icons/${player.icon}`), ...cards.map((card) => loadArt(card.id))]);
  return {icon, vessels: cards.map((card, index) => ({card, art: arts[index], ...PLACES[index]}))};
}

function drawTurns(ctx, p, turns) {
  const number = {size: 118, color: css(p.ink), family: titleFamily(String(turns))}, unit = {size: 56, color: css(p.ink), family: titleFamily("手")};
  ctx.font = `${number.size}px "${number.family}"`;
  const width = ctx.measureText(String(turns)).width, left = WIDTH / 2 - (width + unit.size) / 2;
  write(ctx, String(turns), left, 215, number);
  write(ctx, "手", left + width, 215, unit);
}

function drawSide(ctx, p, player, {icon, vessels}, centerX, crest) {
  for (const {card, art, dx, tall} of [...vessels].reverse()) {
    const x = centerX + dx, y = ridgeAt(crest, x) + SOIL;
    plantVessel(ctx, p, art, x, y, tall);
    write(ctx, card.display_name, x, y + 29, {size: 21, min: 14, max: 160, color: css(p.ink), align: "center"});
  }
  const x = centerX + ICON.dx;
  ctx.save();
  ctx.fillStyle = css(p.ink);
  ctx.beginPath();
  ctx.arc(x, ICON.y, ICON.r, 0, Math.PI * 2);
  ctx.fill();
  ctx.clip();
  if (icon) ctx.drawImage(icon, x - ICON.r, ICON.y - ICON.r, ICON.r * 2, ICON.r * 2);
  ctx.restore();
  const result = RESULTS[player.result], left = centerX + LABEL_DX;
  write(ctx, player.name, left, 535, {size: 38, min: 22, max: 370, color: css(p.ink)});
  write(ctx, result.label, left, result.y, {size: result.size, color: css(p[result.tone]), family: titleFamily(result.label)});
}

module.exports = {renderReplayCard};
