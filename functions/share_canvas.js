/**
 * 共有の画像(デッキ・リプレイ)に共通の部品(GameDesign.md 32章 / Architecture.md 10.21節)。
 * 器・紋章・配色・アイコンは `tools/build_share_art.py` が `data/share_art/` へ書き出したもの。
 */

const fs = require("fs");
const path = require("path");
const {createCanvas, loadImage, GlobalFonts} = require("@napi-rs/canvas");
const palettes = require("./data/share_art/palettes.json");

// Cloud Functions(Linux)のシステムには日本語フォントが無いため、同梱の書体を登録する(無いと文字がすべて豆腐になる)。
const FONT_DIR = path.join(__dirname, "fonts");
const GOTHIC = "Zen Kaku Gothic New", MINCHO = "Zen Old Mincho Display";
GlobalFonts.registerFromPath(path.join(FONT_DIR, "ZenKakuGothicNew-Bold.ttf"), GOTHIC);
GlobalFonts.registerFromPath(path.join(FONT_DIR, "ZenOldMincho-Display.ttf"), MINCHO);
const MINCHO_LETTERS = new Set(fs.readFileSync(path.join(FONT_DIR, "ZenOldMincho-Display.txt"), "utf8"));

// X・Discordの大きいプレビュー(1.91:1)に合わせる。
const WIDTH = 1200;
const HEIGHT = 630;
const TITLE = "砂時計アリーナ";
const JPEG_QUALITY = 88;
const WHITE = "#ffffff";

const ART_DIR = path.join(__dirname, "data", "share_art");
const ART_NAME = /^(icons\/)?\w+$/;
const BASE_CARD = "sand";
// 器の絵の縦横比と、絵の上端から足元までの割合(HourglassForms の BOX と FOOT_Y)。
const VESSEL_RATIO = 440 / 560;
const FOOT = 540 / 560;

/** 器1つの砂の色から作った配色。各色は 0〜1 の [r, g, b]。 */
function paletteOf(id) {
  const colors = palettes.cards[id] || palettes.cards[BASE_CARD];
  return Object.fromEntries(Object.entries(colors).map(([key, hex]) =>
    [key, [1, 3, 5].map((at) => parseInt(hex.slice(at, at + 2), 16) / 255)]));
}

const css = (color, alpha = 1) => `rgba(${color.map((v) => Math.round(Math.min(v, 1) * 255)).join(", ")}, ${alpha})`;
const darken = (color, share) => color.map((v) => v * share);

/** 同梱していない絵は null(その場所だけ空けて描く)。アイコンの名前は人の書いたデータから来るので、フォルダの外は指させない。 */
async function loadArt(name) {
  if (!ART_NAME.test(name)) return null;
  const file = path.join(ART_DIR, `${name}.webp`);
  return fs.existsSync(file) ? loadImage(file) : null;
}

/** いちばんコストの高い砂時計から count 枚(同じコストは図鑑の並び順)。 */
function mainVessels(cards, count) {
  return [...new Map(cards.filter((card) => !card.is_spell).map((card) => [card.id, card])).values()]
    .sort((a, b) => b.cost - a.cost || a.pool_index - b.pool_index)
    .slice(0, count);
}

/** 器を砂に立てる。(x, y) は足元、tall は器の高さ。裾は砂に埋まり、影は日と反対の右手前へ落ちる。 */
function plantVessel(ctx, p, art, x, y, tall) {
  if (!art) return;
  const width = tall * VESSEL_RATIO, below = tall * 0.12, side = width * 0.22, foot = tall * FOOT;
  const canvas = createCanvas(Math.ceil(width + side * 2), Math.ceil(tall + below)), g = canvas.getContext("2d");
  const cx = side + width / 2, reach = width * 0.31;
  g.imageSmoothingQuality = "high";
  g.drawImage(art, side, 0, width, tall);

  g.globalCompositeOperation = "destination-out";
  g.beginPath();
  g.moveTo(0, canvas.height);
  for (let i = 0; i <= 60; i++) {
    const u = i / 30 - 1, heap = Math.exp(-(((u + 0.3) / 0.35) ** 2)) + 0.5 * Math.exp(-(((u - 0.4) / 0.25) ** 2));
    g.lineTo(cx + u * width * 0.62, foot - tall * 0.03 * heap);
  }
  g.lineTo(canvas.width, foot);
  g.lineTo(canvas.width, canvas.height);
  g.fill();

  g.globalCompositeOperation = "destination-over";
  g.translate(cx + reach * 0.42, foot + below * 0.22);
  g.scale(reach * 1.25, below * 0.62);
  const shade = g.createRadialGradient(0, 0, 0, 0, 0, 1), dark = darken(p.sand_low, 0.55);
  for (const [at, alpha] of [[0, 0.62], [0.45, 0.4], [1, 0]]) shade.addColorStop(at, css(dark, alpha));
  g.fillStyle = shade;
  g.beginPath();
  g.arc(0, 0, 1, 0, Math.PI * 2);
  g.fill();
  ctx.drawImage(canvas, x - canvas.width / 2, y - foot);
}

/** 砂術の紋章を、砂に彫った跡として描く。(x, y) は下端の中央。 */
function carveMark(ctx, p, mark, x, y, size) {
  if (!mark) return;
  const pad = size * 0.06, edge = Math.max(size * 0.012, 1);
  const tinted = (color) => {
    const canvas = createCanvas(Math.ceil(size), Math.ceil(size)), g = canvas.getContext("2d");
    g.imageSmoothingQuality = "high";
    g.drawImage(mark, pad, pad, size - pad * 2, size - pad * 2);
    g.globalCompositeOperation = "source-in";
    g.fillStyle = css(color);
    g.fillRect(0, 0, size, size);
    return canvas;
  };
  const left = x - size / 2, top = y - size;
  ctx.drawImage(tinted(darken(p.sand_hi, 1.12)), left + edge, top + edge);
  ctx.drawImage(tinted(darken(p.sand_low, 0.5)), left - edge * 0.7, top - edge * 0.7);
  ctx.drawImage(tinted(darken(p.sand_low, 0.78)), left, top);
}

/** 見出しの書体。無い字が1つでもあれば、字ごとに書体が混ざらないよう全体をゴシックにする。 */
const titleFamily = (text) => ([...text].every((letter) => MINCHO_LETTERS.has(letter)) ? MINCHO : GOTHIC);

/**
 * 文字を1行書き、書いた幅を返す。y は文字の下端の線。
 * @param {{size: number, color: string, family?: string, align?: string, max?: number, min?: number, squeeze?: number}} style
 *   max を超えるときは、幅を squeeze 倍まで詰め、次に min まで小さくし、それでも余れば末尾を「…」にする
 */
function write(ctx, text, x, y, {size, color, family = GOTHIC, align = "left", max = Infinity, min = size, squeeze = 1}) {
  ctx.textAlign = align;
  ctx.textBaseline = "alphabetic";
  ctx.fillStyle = color;
  let now = size;
  const measure = (line) => {
    ctx.font = `${now}px "${family}"`;
    return ctx.measureText(line).width * squeeze;
  };
  while (measure(text) > max && now > min) now -= 1;
  let line = text;
  while (line.length > 1 && measure(line) > max) line = `${line.replace(/…$/, "").slice(0, -1)}…`;
  const width = Math.min(measure(line) / squeeze, max);
  ctx.fillText(line, x, y, width);
  return width;
}

/** コストの印(青い菱形)。(x, y) は中心。 */
function costGem(ctx, x, y, size, cost) {
  const half = size * 0.54, label = String(cost), letter = size * (label.length > 1 ? 0.5 : 0.62);
  ctx.fillStyle = palettes.cost;
  ctx.beginPath();
  ctx.moveTo(x, y - half);
  ctx.lineTo(x + half, y);
  ctx.lineTo(x, y + half);
  ctx.lineTo(x - half, y);
  ctx.fill();
  write(ctx, label, x, y + letter * 0.36, {size: letter, color: WHITE, align: "center"});
}

module.exports = {
  WIDTH, HEIGHT, TITLE, JPEG_QUALITY, WHITE, BASE_CARD,
  paletteOf, css, loadArt, mainVessels, plantVessel, carveMark, titleFamily, write, costGem,
};
