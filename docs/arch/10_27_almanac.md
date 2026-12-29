# 10.27 砂時計図鑑(GameDesign.md 9章「砂時計図鑑・デッキ編集」)

`CardListScreen`(`scripts/ui/card_list_screen.gd`, `SandScreen`)が下の部品を置き、選んだ1枚(`_selected`)と並び順を持つ。
部品は `scripts/ui/almanac/`。置き場所と大きさは、部品ごとに横と縦(`PORTRAIT_*`)の組で持つ。

| クラス | 責務 |
|---|---|
| `AlmanacDune` | 砂丘の一覧。`show_sections()` へ `{"cards", "name"?, "note"?}` の並びを渡す。**見えている段(と前後1段)の器だけを作り、送るのに合わせて使い回す**(254種を全部置くと、部品と絵の控えが端末の記憶を使い切るため)。段の中の幅は `DeckBed.share()` が名前の長さで融通する。持っているかは `owned` で訊く。範囲・列・段の高さは `arrange(plan)` の組(`AlmanacDune.Plan`)で渡し、キーワード辞書(4.3節)も同じ部品で並べる。**絵だけは前後 `READY_ROWS` 段ぶんを、進む向きから先に頼んでおく**(`AlmanacPiece.prepare()`。`StillBaker` は1コマに1枚しか描けず、速く送ると出てから頼んだのでは間に合わないため) |
| `AlmanacPiece` | 砂に立つ1種(器か砂術の札・名前・数字・足元の輪)。未所持は砂で切り抜いた天辺と通し番号。`paint()` は1枚の絵の描き方で、大きい1枚と飛ぶ姿も使う |
| `AlmanacHeading` | テーマ順の見出し1行 |
| `AlmanacGlass` | 日の前の大きい1枚。`leave()`(崩れる)・`arrive()`(着いて立つ)・`turn_over()`(押したときの半回転)。指で回す角度は `GlassSwing`(10.24節)が持ち、返り終えたら上下の砂 `_sand` を入れ替える |
| `AlmanacCard` | 名前・数字・効果の文・フレーバーテキスト。文は `CardWords.paragraphs()`、押せる語は `SandWord` を置いて `word_pressed` を出す。範囲 `Look.text` に収まるまで字を1pxずつ縮める |
| `DemoFrame` | 能力の実演(`CardEffectPreview`。4.0.4節)の枠。**始めるのを遅らせて、動きが済んでから対局画面を作る**(作るのが重く、器の飛ぶ動きが止まって見えるため) |
| `WordWindow` / `DemoWindow` | 語の窓(17章)/ 縦で実演を見せる窓(どちらも10.26節の `SandWindow`) |

- 並びと区切りは `CardLibrary` の並べ替えと `AlmanacGroups`(`scripts/logic/almanac_groups.gd`, static)が作る
- 選び替えは `leave()` → `VesselFlight.fly_shape()` → `arrive()`。**飛んでいるあいだに別の1枚を選んだら、着いたほうのカードと `_selected` を比べて、古いほうは立てない**
- 砂丘の `ScrollContainer` は `clip_contents` を切り、砂の縁へ近づいた段を薄れさせる(縁に立つ器の頭が切れないように)
- `CardWords` は、`SUMMON` で出す砂時計の中身を段落に足す(カードの文が自分で説明しているときは足さない)

合格基準(押せる高さ・字の大きさ・重なり・全カードの文が収まること・選び替え・作る器の数)は `tools/tests/almanac_ui_audit.gd` が縦横で測る。
