/** `/card` の文(GameDesign.md 26章)。絵の中の札と同じ書き方で、分類の名前と折り目が混ざらないことを確かめる。 */
const test = require("node:test");
const assert = require("node:assert/strict");
const {cards} = require("../data/cards.json");
const {buildCardEmbeds} = require("../discord_commands");

const textOf = (id) => buildCardEmbeds(cards.find((card) => card.id === id))[0].description;

test("コスト・攻撃力・体力と、札の全文を出す", () => {
  assert.match(textOf("anchor"), /^コスト 7 \/ 攻撃力 0 \/ 体力 7\n自分のターンの終わりに:/);
  assert.match(textOf("shot"), /^コスト 1 \/ 砂術\n/);
  assert.match(textOf("lock"), /\n効果なし$/);
});

test("どのカードにも、分類の名前・総量・折り目が出ない", () => {
  for (const card of cards) {
    const [{description}] = buildCardEmbeds(card);
    assert.doesNotMatch(description, /(設置|反転|余砂|落砂|被弾|常在):|総量|\||undefined/, card.display_name);
  }
});
