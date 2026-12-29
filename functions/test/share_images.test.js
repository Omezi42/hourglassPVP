/** 共有リンクの画像(Architecture.md 10.21節)。絵の見た目ではなく、どんなデッキでも描けて正しい形で返ることを確かめる。 */
const test = require("node:test");
const assert = require("node:assert");
const {loadImage} = require("@napi-rs/canvas");
const cardsData = require("../data/cards.json");
const {renderDeckSheet} = require("../deck_sheet_canvas");
const {renderReplayCard} = require("../replay_card_canvas");
const {handleDeckShare} = require("../deck_share");
const {loadArt} = require("../share_canvas");

const SPELLS = cardsData.cards.filter((card) => card.is_spell);
const VESSELS = cardsData.cards.filter((card) => !card.is_spell);
const CODE = "12345678";

async function assertPicture(buffer) {
  const image = await loadImage(buffer);
  assert.deepEqual([image.width, image.height], [1200, 630]);
  assert.deepEqual([...buffer.subarray(0, 3)], [0xff, 0xd8, 0xff]);
}

const player = (result, cards, icon = "sand") => ({name: "なまえ", icon, result, cards});
const db = {collection: () => ({doc: (code) => ({get: async () => ({exists: code === CODE, data: () => ({name: "ためし", cards: "sand*30"})})})})};

async function share(query) {
  const seen = {status: 200};
  const res = {
    set: () => res, status: (code) => { seen.status = code; return res; }, type: (type) => { seen.type = type; return res; },
    send: (body) => { seen.body = body; }, json: (body) => { seen.json = body; },
  };
  await handleDeckShare({query}, res, db);
  return seen;
}

test("1種類から30種類まで、砂術だけのデッキも描ける", async () => {
  for (const cards of [VESSELS.slice(0, 1), VESSELS.slice(0, 30), SPELLS.slice(0, 3), []]) await assertPicture(await renderDeckSheet(cards, {name: "👑とても長い名前".repeat(6), code: CODE}));
});

test("リプレイは、勝ち・負け・引き分けと、器の無いデッキを描ける", async () => {
  const deck = VESSELS.slice(0, 15);
  for (const results of [["win", "lose"], ["lose", "win"], ["draw", "draw"]]) await assertPicture(await renderReplayCard({players: results.map((result) => player(result, deck)), turns: 18}));
  await assertPicture(await renderReplayCard({players: [player("win", SPELLS.slice(0, 2)), player("lose", deck, "../../fonts/x")], turns: 120}));
});

test("絵の名前でフォルダの外を指せない", async () => {
  assert.equal(await loadArt("../card_art/sand"), null);
  assert.equal(await loadArt("icons/../sand"), null);
  assert.ok(await loadArt("icons/sand"));
});

test("deckShare は jpg と、前のリンクの png に同じ JPEG を返す", async () => {
  for (const format of ["jpg", "png"]) {
    const seen = await share({code: CODE, format});
    assert.equal(seen.type, "jpeg");
    await assertPicture(seen.body);
  }
  assert.deepEqual((await share({code: CODE, format: "json"})).json, {code: CODE, name: "ためし", cards: "sand*30"});
  assert.equal((await share({code: "00000000", format: "jpg"})).status, 404);
});
