/** カードの詳細の絵(Architecture.md 10.14節)。どんなカードでも描けて正しい形で返り、収まらない文を黙って出さないことを確かめる。 */
const test = require("node:test");
const assert = require("node:assert");
const path = require("path");
const {renderCard, loadImage} = require("../card_canvas");
const palettes = require("../data/share_art/palettes.json");

const COLORS = {attack: "#c07010", health: "#c02530"};
const CARD = {name: "ためし", cost: 3, is_spell: false, attack: 0, health: 5, flavor: "ひとこと。", text: [["出したとき", "カードを|1枚引く"]], palette: palettes.cards.sand};
const art = (id) => loadImage(path.join(__dirname, "..", "data", "share_art", `${id}.webp`));

async function assertPicture({image, fits}) {
  const picture = await loadImage(image);
  assert.deepEqual([picture.width, picture.height], [1200, 630]);
  assert.equal(image.subarray(8, 12).toString(), "WEBP");
  assert.equal(fits, true);
}

test("砂時計・効果の無いカード・砂術を描ける", async () => {
  await assertPicture(renderCard(CARD, await art("sand"), COLORS));
  await assertPicture(renderCard({...CARD, text: []}, await art("sand"), COLORS));
  await assertPicture(renderCard({...CARD, is_spell: true, cost: 10, name: "とても長い名前の砂術"}, await art("shot"), COLORS));
});

test("収まらない文は fits が false になる", async () => {
  const long = Array.from({length: 12}, () => ["出したとき", "自分の砂時計|すべての|体力+1"]);
  assert.equal(renderCard({...CARD, text: long}, await art("sand"), COLORS).fits, false);
  assert.equal(renderCard({...CARD, text: [["", "折り返せない".repeat(12)]]}, await art("sand"), COLORS).fits, false);
});
