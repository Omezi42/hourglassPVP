/**
 * カードの詳細の絵を描いて保存する(Architecture.md 10.14節)。`build_card_art.py` が分担して同時に呼ぶ。
 *   node tools/draw_card_art.js (部品のフォルダ) (書き出す先) (id) (id)…
 */

const fs = require("fs");
const path = require("path");
const {renderCard, loadImage} = require("../functions/card_canvas");

async function main([parts, out, ...ids]) {
  const {colors, cards} = JSON.parse(fs.readFileSync(path.join(parts, "cards.json"), "utf8"));
  for (const id of ids) {
    const {image, fits} = renderCard(cards[id], await loadImage(path.join(parts, `${id}.png`)), colors);
    if (!fits) throw new Error(`${id}: 文が絵に収まらない`);
    fs.writeFileSync(path.join(out, `${id}.webp`), image);
  }
}

main(process.argv.slice(2)).catch((error) => {
  console.error(error.message);
  process.exit(1);
});
