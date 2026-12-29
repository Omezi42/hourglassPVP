---
name: add-hourglass
description: |
  新しい砂時計(カード)を1枚、ゲームに追加する際の一連の手順をまとめたSkill。
  「新しい砂時計『○○』を追加して」といった指示があった場合に使用する。
  仕様の追記、カードResourceの生成、イラストの描画、値付けの実測までを一貫して行う。
  イラストはカードごとに形の記述を1つ書く。画像生成は使わない。
---

# add-hourglass Skill

## 目的

カードを追加していく運用を、定型作業の自動化によって支える。
仕様の追記・Resource生成・イラストの描画・値付けの実測をClaude Codeが引き受ける。

---

## 手順

### 1. 仕様の確認・追記

- `docs/Hourglasses.md` の現行カード一覧と、`docs/design/06_keywords.md`(GameDesign.md 6章: キーワードと値段表)を確認する
- 新しいカードの **コスト / 総量 / キーワードまたは効果** が、既存カードと重複・類似しすぎて
  いないか確認する
- **総量の当たりは値段表から付ける。**バニラの基準総量は `1.9 + 1.33 × コスト` で、
  そこからキーワードの値段を引いた値が出発点になる
- 未確定な部分があれば、コードを書く前に
  「GameDesign.mdを以下のように修正することを提案します」という形で追記案を提示し、
  ユーザーの承認を待つ

### 2. カードResourceの作成

- `data/cards/{id}.tres`(`CardData`)を新規作成し、以下を埋める
  - `id` / `display_name` / `cost` / `total_sand`
  - `pool_index`(追加順の通し番号)。**いま一番大きい番号+1を入れる**。
    砂時計一覧の「追加順」の並び(GameDesign.md 9章 = `docs/design/09_ui.md`)がこれを読む。
    確認は `grep -h pool_index data/cards/*.tres | sort -t= -k2 -n | tail -1`
  - `keywords`(`CardEnums.Keyword`。0個でよい)
  - `effects`(`CardEffectData` = トリガー × ターゲット × エフェクト。0個でよい)
  - `brief_text`(手札の一言)/ `board_text`(場の一言)/ `full_text`(全文)。書き方は GameDesign.md 6章「札での書き方」。
    キーワードだけのカードは空でよい。`docs/Hourglasses.md` の表の「効果」は、分類名つきで別に書く
- 既存の `CardEnums.EffectType` で表現できない効果の場合は、新しいエフェクト種別と
  `CardEffectResolver` のハンドラの追加が必要になる旨をユーザーに伝え、実装前に承認を得る
  (仕様変更フローに従う)

### 3. イラストの描画

**砂時計の絵は、カードごとに形の記述を1つ書く**(GameDesign.md 9章 / Architecture.md 10.19節 =
`docs/arch/10_19_hourglass_shader_art.md`)。ガラスと砂は全種共通で、カードが描くのは**器そのものの形**。

- `tools/forms/{id}.py` を置く。既存の記述を見本にし、`form_lib.py` の道具で `back`(ガラスより奥)と
  `front`(ガラスより手前)を書く。設計図の座標は x = −220〜220、y = 0〜560(足元が 560)。
  絵が枠の縁で平らに切れるときは、`GLASS` に `fit=0.97` のような倍率を足して全体を縮める
- **器がモチーフの形になっているか**を最初に確かめる。柱と板の枠に飾りを足すのではなく、輪郭だけで名前が当たる形にする。
  モチーフはカード名と世界観から引く(能力の分類にしない)
- ガラスの形は9種(round / drop / cone / box / tube / bell / ball / gem / slim)から、器に合うものを選ぶ。
  細いガラスほど砂の量が読みにくいため、器が許すかぎり太いものにする
- 面は明と陰の2つに硬く割る(光は左上から1つ)。線の飾りで埋めず、大きな面で形を出す
- `data/hourglass_sands.tres` へ `"{id}": {"sand": [r, g, b]}` を1行足す。砂の質感を変えるなら `"texture"`
  (grain / liquid / crystal / glow / stardust)も足す。**隣の色のカードと見分けが付く色にする**
- `python tools/forms/build.py {id}` で `data/hourglass_forms/{id}.tres` を作り、`Godot --headless --path . --import` で取り込む。
  紋章(器の影をガラスの形に抜いたもの)は同時に作られる。別の絵を探して足さない
- 場の駒・手札・図鑑の大きさで、**既存の器と並べた**スクリーンショットを人に渡し、採否の判定を待つ。
  渡す前に、紋章だけを見て何のカードか当てられるかを確かめる
- **砂術は器を持たない。**同じ場所に、砂へ描く模様を1つ書く(`build.py` が距離の絵 `assets/spells/{id}.png` を作る)。砂の色は1行足す

### 3c. カードの演出(省略しない)

**新しいカードは演出とセットで追加する**(GameDesign.md 9章「カードの演出」)。
カードの個性は、絵に加えて演出でも出す。**描いてよいのは砂粒と、器の影から作った形だけ**(光の筋・光条は使わない)。

- 見せ方を1〜2行で決め、9章の「カードの演出」の表へ1行足す(仕様の追記として承認を取る)
- 効果を持つカードは `scripts/ui/signature/moves/{id}_effect.gd`、効果を持たないカードは
  `{id}_entrance.gd` を置き(どちらも `SandPlay` を継ぐ。書き方は Architecture.md 10.10.4節)、`SignatureLibrary` の表へ1行足す。
  既存の `moves/` を見本にする
- **型の色と、盤面を揺らすかどうかは守る**(打撃なら揺らす / 払拭ならくすんだ色)。変えるのは効果が届くまでだけ
- 尺は1.2秒以内。専用の効果音は登場と、コスト6以上のカードの効果にだけ付ける(`tools/sfx_signatures.py` に `sig_{id}` を足し、打点の秒を演出の `at()` と揃える。据わる音は入れない。`python tools/build_sfx.py assets/sfx sig_{id}` で書き出す)
- 使い回せる像の形は `SandForms`、砂の出し方は `SandBrush` へ足す
- `python tools/fx_review/shoot.py {演出}` で録り、判定画面(`python tools/fx_review/server.py`)で見せて判断を待つ

### 4. 値付けの実測

- `tools/balance/run_v5_card_check.gd` で、そのカードを2枚含むデッキの勝率を測る
  ```
  Godot --headless --path . --script tools/balance/run_v5_card_check.gd -- \
      focus={id} games=800 seed=42
  ```
- 50%から大きく外れていたら総量を±1して測り直す。**800戦の測定誤差は±3.5pt程度**なので、
  50%±5pt に収まれば十分とみなし、それ以上は誤差を追いかけるだけになる
- **混成デッキの平均勝率(`run_v5_simulation.gd` のカード別勝率)で1枚の強さを判断しない。**
  20種のプールから20枚を引くと1デッキに13種前後が入り、1枚の差が現れない
- 総量が下限(2)に達しても勝率が下がらない効果は、**コストを上げても釣り合わない**。
  効果そのものを弱める提案を出す(ハンマー・スイープで実際にそうなった)

### 5. 検証

- gdformat / gdlint を実行する
- `tools/tests/run_tests.gd` を実行し、`CardLibrary` が新しいカードを読めることを確認する
  (枚数を数えているテストがあるため、期待値の更新が要る場合がある)
- 一覧画面とデッキ編集画面をレンダリングし、表示が崩れていないか目で確かめる

### 6. お知らせの投稿(省略しない)

**カードを1枚足したら、必ず #お知らせ へ紹介を投稿する**(ユーザーの指示)。
実装だけして黙って終わらせない。手順は次のとおりで、**2通に分ける**。

1. 能力の実演動画と、紹介と `/card` に使うカードの絵を焼き、**コミットする**
   ```
   bash tools/discord/build_effect_video.sh {id}
   python tools/build_card_art.py {id}
   python tools/build_share_art.py
   ```
   出力先の `functions/data/effect_videos/` `card_art/` は `/card` と正午のカードスポットライトが
   jsDelivr経由で読む場所。コミットし忘れるとそのカードの実演・画像がDiscordで出ない
2. 下書きを `tools/discord/drafts/cards/{id}-1.md` `-2.md` へ書く。
   **文面はすなえるの口調**(一人称「ぼく」・語尾「〜だよ」)で、1通目は
   `## ⌛ 砂時計紹介 ── {名前}` の見出しとコスト・攻撃力・体力・持っている語、
   2通目はその語が実際に何をするかを短く。効果は札の全文(`full_text`)と同じ言い方で書く。
   口調は既存の `tools/discord/drafts/cards/` を見本にする
3. `--dry-run` で確認してから投稿する
   ```
   python tools/discord/discord_post.py tools/discord/drafts/cards/{id}-1.md --attach functions/data/card_art/{id}.webp
   python tools/discord/discord_post.py tools/discord/drafts/cards/{id}-2.md --attach functions/data/effect_videos/{id}.mp4
   ```
4. 返ってきた message_id を `tools/discord/posted.json` の
   `announce_webhook_url` へ記録する(あとで文面を直して差し替えられるようにするため)

**カードセットをまとめて足したときは、1枚ずつの2通ではなくセット全体を1通にまとめる**
(`tools/discord/drafts/cards/pack-58-1.md` が見本)。Web版へ書き出すまでプレイヤーは触れないので、
「追加したよ」ではなく「次のアップデートで追加される予定だよ」と予告の形で書く。
追加からだいぶ経って未告知に気づいた場合は、告知するか尋ね、断られたら出さない。

**動画を作ったら、能力が盤面に映っているか人に見せる**
(`functions/data/effect_videos/{id}.mp4` を `SendUserFile` で渡す)。実演の台本は
キーワードとトリガーから自動で組む(`CardEffectPlan`)ため、新しい組み合わせで効果が
出ない局面になっていないかはここで気づく。良し悪しの判定は人が行う。

### 7. 仕様書への反映と完了報告

- `docs/Hourglasses.md` のカード表へ、実測した勝率とともに1行足す
- 報告する内容
  - 追加したカード(コスト/総量/効果)と、値付けの根拠となった実測値
  - 器の形のモチーフ
  - 次に追加候補となりそうな方向性(あれば)

---

## 注意事項

- 1回のSkill実行で追加するカードは1枚までとする(実装単位を小さく保つ方針による)
- 仕様書(GameDesign.md / Hourglasses.md)とデータが常に一致している状態を保つ
- **同名カードはデッキに2枚まで**という制限があるため、デッキ編集・シミュレータの
  どちらもこの前提で動く。新しいカードもこの制限の対象になる
- 効果のバランス(強すぎる・弱すぎる)についての懸念があれば、実装前にユーザーへ伝える
