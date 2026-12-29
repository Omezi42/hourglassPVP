# 4.3 キーワード辞書(GameDesign.md 17章)

| クラス | 責務 |
|---|---|
| `KeywordEntries`(`scripts/ui/keyword_entries.gd`, static) | 辞書の中身。項目 → 見出し(札での書き方。`CardWords` から引く)・説明・実演に使う1枚の選び方・分類(常在 / きっかけ)と、並び順を1箇所へ持つ。`entry_of_words()` は札の全文の「いつ」から項目を引く |
| `KeywordDictScreen`(`scripts/ui/keyword_dict_screen.gd`, `SandScreen`) | 空に語の一覧(`SandWord`)、中央に大見出し・説明・実演(`DemoFrame`)、砂にその語を持つ砂時計(`AlmanacDune`。10.27節)。座標は `Plan` の組で横と縦を持ち、数が少ない語は `Plan.lone` の並べ方で大きく立てる。押した砂時計は `card_requested` で `Main` へ渡し、図鑑へ移る(4.2節の行き来の道) |
| `WordWindow`(`scripts/ui/almanac/word_window.gd`, `SandWindow`) | 図鑑で押した1語の窓(10.27節)。見出し・説明・実演・持つカードは、辞書画面と同じ `KeywordEntries` から引く |

**`CardEnums` は「語と文を返す」既存の責務のまま変えない。**並び順・分類・実演の割り当ては
辞書側の関心であり、対局のロジックが読む語彙へ表示の都合を混ぜないため `KeywordEntries` が持つ。

**その語を持つ砂時計は表へ書かず、`CardLibrary` から実行時に集める**
(`KeywordEntries.cards_with()`。砂術は除く)。カードを1枚追加したときに辞書を書き換える作業が
発生しないことが、データ駆動で運用する(1章)ための条件になる。

**トリガー(設置 / 反転 / 余砂)は `Keyword` とは別の enum のため、辞書の項目は
`{"kind": ..., "value": ...}` の形で持つ**。両者を1つの整数へ混ぜると、値が衝突していないことを
呼び出し側が知っている前提のコードになる。

**実演は `KeywordEntries.demo()` が選んだ1枚を、その語の段だけに絞って再生する**
(`CardEffectPreview.show_card(card, kind)`。段は `CardEffectPlan.keyword_kind()` / `trigger_kind()`)。

合格基準は `tools/tests/dict_ui_audit.gd`(全部の語の字と押せる高さ・立つ砂時計がその語を持つこと・押すと図鑑を頼むこと)が見る。
