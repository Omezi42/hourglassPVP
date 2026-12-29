/**
 * Discord で使う画像(更新のバナー・目玉の紹介・サーバーのアイコン)と、ゲームの起動画面を描く。`promo_art.py` が呼ぶ。
 *   node tools/discord/draw_promo.js (banner|spotlight|icon|splash) (書き出す先) (中身のJSON)
 * 空と砂丘・器の立て方・書体は、共有リンクの画像(functions/)と同じ部品を使う。
 */

const fs = require("fs");
const {createCanvas, loadImage} = require("@napi-rs/canvas");
const {paintScene} = require("../../functions/sand_scene");
const {
  WIDTH, HEIGHT, TITLE, BASE_CARD, MINCHO,
  paletteOf, css, loadArt, plantVessel, carveMark, write, costGem,
} = require("../../functions/share_canvas");
const CARDS = new Map(require("../../functions/data/cards.json").cards.map((card) => [card.id, card]));

const darken = (color, share) => color.map((v) => v * share);
const FOLD = "|";
const CENTER = WIDTH / 2;
const EDGE_TEXT = {size: 22, x: WIDTH - 36, y: HEIGHT - 24};
const SIDE = 60;
// 画像を2枚付けた投稿では横に並び、左右が切られて真ん中の正方形しか見えない。読むものはこの幅へ寄せる。
const SQUARE = HEIGHT - 26;

const BANNER = {
  pose: {
    disc: [CENTER, 212], r: 196, horizon: 380,
    dunes: [[930, 254, 0.2, 0.2], [236, 286, 0.15, 0.13], [1150, 316, 0.12, 0.2]],
    crest: [[-60, 336], [210, 384], [CENTER, 370], [960, 390], [1260, 338]],
  },
  vessel: {y: 394, tall: 372},
  word: {text: "アップデート", y: 437, size: 103},
  news: {y: 509, size: 46, min: 38, pitch: 53, lines: 2},
  version: {gap: 44, size: 31},
};

const MARK_SHARE = 0.68;
const SPOTLIGHT = {
  disc: {y: 338, r: 172},
  horizon: 420,
  dunes: [[860, 262, 0.16, 0.24], [300, 306, 0.13, 0.1], [1130, 300, 0.1, 0.2]],
  title: {y: 94, size: 68, min: 46},
  subtitle: {y: 145, size: 31, min: 27},
  // 段の数ごとの、足元の高さ・器の高さ・1枚ぶんの幅の上限
  rows: {1: {feet: [512], tall: 306, pitch: 224}, 2: {feet: [354, 556], tall: 172, pitch: 238}},
  rowMax: 5,
  max: 8,
  label: {size: 32, min: 20, share: 0.13},
};

async function banner({version, news, card}) {
  const p = paletteOf(card), {pose, vessel, word, version: day} = BANNER, lines = news ? news.split(FOLD) : [];
  if (lines.length > BANNER.news.lines) throw new Error(`添え書きは${BANNER.news.lines}行まで`);
  const canvas = createCanvas(WIDTH, HEIGHT), ctx = canvas.getContext("2d");
  ctx.drawImage(paintScene(WIDTH, HEIGHT, p, pose), 0, 0);
  plantVessel(ctx, p, await vesselArt(card), CENTER, vessel.y, vessel.tall);
  plantWord(ctx, p, word.text, CENTER, word.y, word.size);
  lines.forEach((line, index) => centered(ctx, line, BANNER.news.y + BANNER.news.pitch * index, {...BANNER.news, color: css(p.ink)}));
  write(ctx, version, CENTER, BANNER.news.y + BANNER.news.pitch * (lines.length - 1) + day.gap, {size: day.size, color: css(p.ink_soft), align: "center"});
  signature(ctx, p);
  return canvas;
}

async function spotlight({title, subtitle, cards}) {
  const {rows, rowMax, label} = SPOTLIGHT;
  if (cards.length > SPOTLIGHT.max) throw new Error(`カードは${SPOTLIGHT.max}枚まで`);
  const entries = await Promise.all(cards.map(async (id) => ({card: cardOf(id), art: await artOf(id)})));
  const p = paletteOf(cards[0] || BASE_CARD), lines = entries.length > rowMax ? 2 : 1, {feet, tall: tallest, pitch} = rows[lines];
  const columns = Math.ceil(entries.length / lines), width = entries.length < rowMax ? pitch * 1.2 : pitch;
  const tall = Math.min(tallest, width / 0.93), mark = tall * MARK_SHARE;
  // 砂術は砂に彫るので、混ざるときは彫る所まで砂丘を高くする
  const top = feet[0] - (entries.some(({card}) => card.is_spell) ? mark + 34 : 66);
  const crest = [[-60, top + 6], [270, top - 14], [640, top + 8], [980, top - 12], [1260, top + 16]];
  const pose = {disc: [CENTER, SPOTLIGHT.disc.y], r: SPOTLIGHT.disc.r, horizon: SPOTLIGHT.horizon, dunes: SPOTLIGHT.dunes, crest};
  const canvas = createCanvas(WIDTH, HEIGHT), ctx = canvas.getContext("2d");
  ctx.drawImage(paintScene(WIDTH, HEIGHT, p, pose), 0, 0);
  const spots = entries.map((entry, index) => {
    const row = Math.floor(index / columns), count = Math.min(columns, entries.length - row * columns);
    return {...entry, x: CENTER + (index % columns - (count - 1) / 2) * width, y: feet[row]};
  });
  const letter = Math.max(Math.min(tall * label.share, label.size), label.min);
  for (const {card, art, x, y} of spots) {
    if (card.is_spell) carveMark(ctx, p, art, x, y - 4, mark);
    else plantVessel(ctx, p, art, x, y, tall);
  }
  for (const {card, x, y} of spots) {
    const reach = card.is_spell ? mark : tall;
    costGem(ctx, x - (card.is_spell ? mark * 0.52 : tall * 0.35), y - reach * 0.87, tall * 0.21, card.cost);
    write(ctx, card.display_name, x, y + 8 + letter, {size: letter, min: 14, max: width - 12, color: css(p.ink), align: "center"});
  }
  centered(ctx, title, SPOTLIGHT.title.y, {...SPOTLIGHT.title, color: css(p.text), family: MINCHO});
  centered(ctx, subtitle, SPOTLIGHT.subtitle.y, {...SPOTLIGHT.subtitle, color: css(p.accent)});
  signature(ctx, p);
  return canvas;
}

const signature = (ctx, p) => write(ctx, TITLE, EDGE_TEXT.x, EDGE_TEXT.y, {size: EDGE_TEXT.size, color: css(p.ink), align: "right"});

function cardOf(id) {
  if (!CARDS.has(id)) throw new Error(`無いカード: ${id}`);
  return CARDS.get(id);
}

async function vesselArt(id) {
  if (cardOf(id).is_spell) throw new Error(`砂術には器が無い: ${id}`);
  return artOf(id);
}

async function artOf(id) {
  const art = await loadArt(id);
  if (!art) throw new Error(`器の絵が無い: ${id}(先に tools/build_share_art.py を回す)`);
  return art;
}

/** 中央に1行書く。真ん中の正方形に収まるまで min を下限に縮め、それでも長ければ左右へはみ出す。画像の幅も超える文は、描かずに止める。 */
function centered(ctx, text, y, {size, min, color, family}) {
  const ruler = createCanvas(1, 1).getContext("2d");
  const full = write(ruler, text, 0, 0, {size, family, color});
  const fitted = Math.max(Math.min(size, size * SQUARE / full), min);
  if (full * fitted / size > WIDTH - SIDE * 2) throw new Error(`文が長くて入らない: ${text}`);
  write(ctx, text, CENTER, y, {size: fitted, color, family, align: "center"});
}

/** 題字を砂に埋める(ゲームのタイトルと同じ、象牙色の字に夜の色の縁)。(x, y) は字の足元の中央。 */
function plantWord(ctx, p, text, x, y, size) {
  const canvas = createCanvas(WIDTH, HEIGHT), g = canvas.getContext("2d");
  g.font = `${size}px "${MINCHO}"`;
  g.textAlign = "center";
  g.lineJoin = "round";
  g.lineWidth = size * 0.17;
  g.strokeStyle = css(p.plate_low);
  g.fillStyle = css(p.text);
  g.strokeText(text, x, y);
  g.fillText(text, x, y);
  const half = g.measureText(text).width / 2 + size * 0.2, deep = size * 0.03;
  g.globalCompositeOperation = "destination-out";
  g.beginPath();
  g.moveTo(x - half, HEIGHT);
  for (let at = -half; at <= half; at += 4) {
    const u = at / size;
    g.lineTo(x + at, y + size * 0.035 - deep * (0.8 * Math.sin(u * 2.3 + 0.8) + 0.5 * Math.sin(u * 5.1)));
  }
  g.lineTo(x + half, HEIGHT);
  g.fill();
  ctx.save();
  ctx.filter = `blur(${size * 0.07}px)`;
  ctx.fillStyle = css(darken(p.sand_low, 0.5), 0.55);
  ctx.beginPath();
  ctx.ellipse(x + size * 0.12, y + size * 0.03, half * 0.98, size * 0.09, 0, 0, Math.PI * 2);
  ctx.fill();
  ctx.restore();
  ctx.drawImage(canvas, 0, 0);
}

const ICON_SIZE = 512;
const MIDDLE = ICON_SIZE / 2;

// ガラスの部屋の上端・下端・いちばん広い所の半分・首の半分と、縁の太さ。
const GLASS = {top: 92, bottom: 420, wide: 126, neck: 13, rim: 15};
const CAP = {half: 158, tall: 46, top: 52, bottom: 414, round: 13};
const SUN = {y: 176, r: 80};

/** 砂時計の上の部屋に沈む日、下の部屋に砂丘。 */
function icon() {
  const p = paletteOf(BASE_CARD), canvas = createCanvas(ICON_SIZE, ICON_SIZE), ctx = canvas.getContext("2d");
  const under = ICON_SIZE * 3, flat = [[-60, under], [ICON_SIZE + 60, under]], none = [0, under, 0, 0];
  const sky = {disc: [MIDDLE, under], r: 1, horizon: ICON_SIZE, dunes: [none, none, none], crest: flat};
  ctx.drawImage(paintScene(ICON_SIZE, ICON_SIZE, p, sky), 0, 0);
  glow(ctx, MIDDLE, MIDDLE, 250, css(p.haze, 0.55), css(p.haze, 0));

  const {rim} = GLASS, edge = ctx.createLinearGradient(MIDDLE - GLASS.wide, 0, MIDDLE + GLASS.wide, 0);
  for (const [at, color] of [[0, p.text], [0.55, p.sand_hi], [1, p.sand_low]]) edge.addColorStop(at, css(color));
  ctx.save();
  ctx.shadowColor = css(p.plate_low, 0.7);
  ctx.shadowBlur = 18;
  ctx.shadowOffsetX = 5;
  ctx.shadowOffsetY = 8;
  glassPath(ctx, rim);
  ctx.fillStyle = edge;
  ctx.fill();
  ctx.restore();

  const inside = {
    disc: [MIDDLE, SUN.y], r: SUN.r, horizon: 330,
    dunes: [[318, 300, 0.5, 0.6], [150, 318, 0.4, 0.4], none],
    crest: [[60, 384], [170, 366], [MIDDLE, 330], [330, 356], [460, 384]],
  };
  ctx.save();
  glassPath(ctx, 0);
  ctx.clip();
  // ガラスの中は外の夜より明るくして、小さくしても日と地が分かれるようにする
  ctx.drawImage(paintScene(ICON_SIZE, ICON_SIZE, {...p, sky_top: p.sky_low, sky_low: p.mid_lit, disc_color: p.sand_hi}, inside), 0, 0);
  ctx.fillStyle = css(p.sand_hi);
  ctx.fillRect(MIDDLE - 5, SUN.y + SUN.r - 4, 10, 340 - SUN.y - SUN.r);
  glassPath(ctx, 0);
  ctx.strokeStyle = css(p.plate_low, 0.5);
  ctx.lineWidth = 9;
  ctx.stroke();
  ctx.restore();
  for (const y of [GLASS.top + 62, GLASS.bottom - 86]) shine(ctx, y, css(p.text, 0.6));

  const stone = paintScene(ICON_SIZE, ICON_SIZE, p, {...sky, crest: [[-60, -90], [ICON_SIZE + 60, -90]]});
  for (const y of [CAP.top, CAP.bottom]) cap(ctx, p, stone, y);
  return canvas;
}

function glow(ctx, x, y, r, inner, outer) {
  const light = ctx.createRadialGradient(x, y, 0, x, y, r);
  light.addColorStop(0, inner);
  light.addColorStop(1, outer);
  ctx.fillStyle = light;
  ctx.fillRect(0, 0, ICON_SIZE, ICON_SIZE);
}

/** 2つの部屋を首でつないだガラスの形。grow だけ外へ太らせる。 */
function glassPath(g, grow) {
  const {top, bottom} = GLASS, wide = GLASS.wide + grow, neck = GLASS.neck + grow, mouth = GLASS.wide * 0.8 + grow;
  const side = (way, from, turn) => {
    const x = (v) => MIDDLE + way * v, y = (v) => from + turn * v, half = (bottom - top) / 2;
    return {x, y, half};
  };
  const right = side(1, top, 1), left = side(-1, bottom, -1);
  g.beginPath();
  g.moveTo(MIDDLE - mouth, top);
  for (const {x, y, half} of [right, left]) {
    g.lineTo(x(mouth), y(0));
    g.bezierCurveTo(x(wide * 0.95), y(14), x(wide), y(34), x(wide), y(58));
    g.bezierCurveTo(x(wide), y(112), x(neck), y(half - 34), x(neck), y(half));
    g.bezierCurveTo(x(neck), y(half + 34), x(wide), y(half * 2 - 112), x(wide), y(half * 2 - 58));
    g.bezierCurveTo(x(wide), y(half * 2 - 34), x(wide * 0.95), y(half * 2 - 14), x(mouth), y(half * 2));
  }
  g.closePath();
}

/** ガラスの左上に入る光。 */
function shine(ctx, y, color) {
  ctx.strokeStyle = color;
  ctx.lineWidth = 11;
  ctx.lineCap = "round";
  ctx.beginPath();
  ctx.arc(MIDDLE - 30, y, 72, Math.PI * 0.92, Math.PI * 1.17);
  ctx.stroke();
}

/** 砂を固めた口金。上の明るい面と、下の陰の面に割る。 */
function cap(ctx, p, stone, y) {
  const {half, tall, round} = CAP, left = MIDDLE - half;
  ctx.save();
  ctx.shadowColor = css(p.plate_low, 0.75);
  ctx.shadowBlur = 14;
  ctx.shadowOffsetY = 8;
  ctx.beginPath();
  ctx.roundRect(left, y, half * 2, tall, round);
  ctx.fillStyle = css(p.sand_low);
  ctx.fill();
  ctx.restore();
  ctx.save();
  ctx.beginPath();
  ctx.roundRect(left, y, half * 2, tall, round);
  ctx.clip();
  ctx.drawImage(stone, 0, 0);
  ctx.fillStyle = css(darken(p.sand_low, 0.55), 0.55);
  ctx.beginPath();
  ctx.moveTo(left, y + tall * 0.66);
  for (let x = 0; x <= half * 2; x += 8) ctx.lineTo(left + x, y + tall * (0.66 + 0.05 * Math.sin(x * 0.045 + y)));
  ctx.lineTo(left + half * 2, y + tall);
  ctx.lineTo(left, y + tall);
  ctx.fill();
  ctx.fillStyle = css(p.text, 0.6);
  ctx.fillRect(left, y, half * 2, 5);
  ctx.restore();
}

const SPLASH = {
  size: 1024,
  sun: {y: 336, r: 262, halo: 336},
  vessel: {top: 84, shadow: {blur: 22, x: 8, y: 10}},
  title: {y: 778, size: 106},
};

/** 起動画面。日の前に砂時計が立ち、下に題字。地は透けていて、後ろの夜の色が見える。art は等倍で貼る器の絵。 */
async function splash({art: source}) {
  const {size, sun, vessel, title} = SPLASH, middle = size / 2, under = size * 3, none = [0, under, 0, 0];
  const p = paletteOf(BASE_CARD), canvas = createCanvas(size, size), ctx = canvas.getContext("2d"), art = await loadImage(source);
  const halo = ctx.createRadialGradient(middle, sun.y, sun.r * 0.9, middle, sun.y, sun.halo);
  for (const [at, alpha] of [[0, 0.5], [0.4, 0.2], [1, 0]]) halo.addColorStop(at, css(p.haze, alpha));
  ctx.fillStyle = halo;
  ctx.fillRect(0, 0, size, size);
  ctx.save();
  ctx.beginPath();
  ctx.arc(middle, sun.y, sun.r - 1, 0, Math.PI * 2);
  ctx.clip();
  const pose = {disc: [middle, sun.y], r: sun.r, horizon: 720, dunes: [none, none, none], crest: [[-60, under], [size + 60, under]]};
  ctx.drawImage(paintScene(size, size, p, pose), 0, 0);
  ctx.restore();
  ctx.save();
  ctx.shadowColor = css(p.plate_low, 0.45);
  ctx.shadowBlur = vessel.shadow.blur;
  ctx.shadowOffsetX = vessel.shadow.x;
  ctx.shadowOffsetY = vessel.shadow.y;
  ctx.drawImage(art, middle - art.width / 2, vessel.top);
  ctx.restore();
  write(ctx, TITLE, middle, title.y, {size: title.size, color: css(p.text), family: MINCHO, align: "center"});
  return canvas;
}

const KINDS = {banner, spotlight, icon, splash};

async function main([kind, out, options]) {
  const canvas = await KINDS[kind](JSON.parse(options));
  fs.writeFileSync(out, canvas.toBuffer("image/png"));
}

main(process.argv.slice(2)).catch((error) => {
  console.error(error.message);
  process.exit(1);
});
