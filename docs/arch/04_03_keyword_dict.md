# 4.3 キーワード辞書(GameDesign.md 17章)

| クラス | 責務 |
|---|---|
| `KeywordEntries`(`scripts/ui/keyword_entries.gd`, static) | 辞書の中身。項目 → 見出し(札での書き方。`CardWords` から引く)・説明・実演に使う1枚の選び方・分類(常在 / きっかけ)と、並び順を1箇所へ持つ。`entry_of_words()` は札の全文の「いつ」から項目を引く |
| `KeywordDictScreen`(`scripts/ui/keyword_dict_screen.gd`, Control) | 左=語の一覧 / 右=選んだ語の詳細。共通の `ScreenHeader` を使う。一覧は `KeywordEntries.CATEGORY_NAMES` の小見出しで分類ごとに区切り、ボタンには語だけを書く |
| `KeywordEntryView`(`scripts/ui/keyword_entry_view.gd`, VBoxContainer) | 1語ぶんの表示(語 / 説明 / 実演 / その語を持つ砂時計)。辞書画面の右カラム |
| `WordWindow`(`scripts/ui/almanac/word_window.gd`, `SandWindow`) | 図鑑で押した1語の窓(10.27節)。見出し・説明・実演・持つカードは、辞書画面と同じ `KeywordEntries` から引く |

**`CardEnums` は「語と文を返す」既存の責務のまま変えない。**並び順・分類・実演の割り当ては
辞書側の関心であり、対局のロジックが読む語彙へ表示の都合を混ぜないため `KeywordEntries` が持つ。

**その語を持つ砂時計は表へ書かず、`CardLibrary` から実行時に集める**
(`KeywordEntries.cards_with()`)。カードを1枚追加したときに辞書を書き換える作業が
発生しないことが、データ駆動で運用する(1章)ための条件になる。

**トリガー(設置 / 反転 / 余砂)は `Keyword` とは別の enum のため、辞書の項目は
`{"kind": ..., "value": ...}` の形で持つ**。両者を1つの整数へ混ぜると、値が衝突していないことを
呼び出し側が知っている前提のコードになる。

**実演は `KeywordEntries.demo()` が選んだ1枚を、その語の段だけに絞って再生する**
(`CardEffectPreview.show_card(card, kind)`。段は `CardEffectPlan.keyword_kind()` / `trigger_kind()`)。
