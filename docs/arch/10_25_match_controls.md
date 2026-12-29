# 10.25 札の文と、対局の操作(GameDesign.md 6章「札での書き方」・9章「操作」「札で読む」)

## 札の文

`CardData` が3つの欄を持つ(`.tres` に書く。改行と `|` の意味は欄ごとに決まっている)。

| 欄 | 中身 |
|---|---|
| `brief_text` | 手札の一言。改行で2段まで |
| `board_text` | 場の一言。空白と `\|`(1行のときは何も出ない)が折ってよい所。1行に入らないとき、`CardFaceType.two_rows()` が2段の長さのそろう所で折る |
| `full_text` | 全文。1行が1段落の「いつ:何が起こる」(いつが無ければ `:` から始める)。`\|` は折り返してよい文節の切れ目 |

- 引くのは `CardWords`(`scripts/logic/card_words.gd`、staticのみ)だけ。守護など5語の説明と「攻撃はできない」「反転はできない」は
  ここが1か所で足し、データには書かない(文言が枚数ぶんに散らばらないように)
- 場の駒は `CardWords.standing(unit)` / `CardWords.unit_paragraphs(unit)` が、与えられた語・消された状態・与えられた効果を反映して返す
- 場の一言が入りきらないときに残す順は `CardWords.standing_words(unit)` が語ごとの `Keep` で返し、
  どこまで入るかは `CardViewText` が `NOTE_LEAST` の字の大きさで決めて `CardWords.joined()` で文に戻す(幅を知るのは描く側だけのため)
- 全カードが3つの文を持つこと・文の中の数が効果の数と合うこと・1段の字数・6章で使わないと決めた言い方が無いこと・同じことの別の言い方が混ざらないこと(`UNEVEN`)は `collection_display_tests.gd` が見る。
  文を持たなくてよいのは、語だけのカードと何も持たないカードだけ

## 札を描く部品

| クラス | 責務 |
|---|---|
| `CardFaceType`(`scripts/ui/hand/card_face_type.gd`) | 文の組み方。文節での折り返し(行を増やさず、いちばん長い行が最も短くなる折り方。かっこの補足は必ず行を改める)と、数字だけ大きい行 |
| `CardFaceInk`(`scripts/ui/hand/card_face_ink.gd`) | 面の絵の上へ描くもの全部(コスト・名前・攻撃力と体力・一言・全文・出せない理由)。`Look` に値を入れて渡す。`open` が0なら手札の大きさ、1なら読む大きさ。動かない札は `paint_rest()` で、字 → 印の面 → 数字の順にまとめて描く(面と字が替わるたびに描画の回数が増えるため) |
| `HandCard`(`scripts/ui/hand/hand_card.gd`) | 動く札1枚。`open`(読む大きさへ育つ)と `melt`(ほどけて器になる)を持つ。**止まっている間は `CardFaceArt.picture()` の1枚絵**で、育つ・ほどける間だけ生のシェーダーと器に替える |
| `HandCardPaint` | 動かない札(一覧・図鑑・デッキ・マリガン)。同じ `CardFaceInk` を `open = 0` で使う |

## 操作の部品

**何を選んでいるかは `CardMatchSelection` だけが持つ。**札の姿(浮く・付いてくる・立つ・構える)も矢印も、毎コマそこから決める
(指の側にも状態を持つと、取り消しや手番の移りで片方だけが残るため)。

| クラス | 責務 |
|---|---|
| `MatchSurface`(`scripts/ui/hand/match_surface.gd`) | 手札と12枠の上を覆う透明な受け口。`_has_point()` が真なのは札・駒・空き枠の上だけで、ほかは下の部品へ通す。駒と札は自分では入力を受けない。指を取られたとき(`is_canceled()`)と別の窓へ移ったときは、離したことにせず `CardMatchGesture.abandon()` でやめる |
| `CardMatchGesture`(`scripts/ui/hand/card_match_gesture.gd`) | 指の動きを読み取り、選択と手へ変える。触れる・持ち上げる・運ぶ・狙う・離すと、乗せた駒の反応 |
| `CardMatchPull`(`scripts/ui/hand/card_match_pull.gd`) | 自分の駒を引く操作(手前=反転、相手へ=攻撃) |
| `CardMatchFlipRight`(`scripts/ui/card_match_flip_right.gd`) | 反転権のボタンと、そこからつまんで運ぶ粒 |
| `CardMatchHand`(`scripts/ui/hand/card_match_hand.gd`) | 手札の並びと札の動き(ばね)。`sync()` が状態の手札と札を合わせ、使った札は `send_off()` で送り出し、`sent_off(使えたか)` で抜くか戻すかを決める。場へ出す演出(`CardPlaceFx`)は `hand_over(枠)` で飛んでいる札を受け取る |
| `CardMatchReader`(`scripts/ui/hand/card_match_reader.gd`) | 駒の脇・直前の手・ログの器の近くへ立てる読む札と、下の端の状態の1行 |
| `CardMatchTouch` | 押して決める側の分岐(枠・駒・相手の体力)と攻撃の適用。引いて決める側も最後は同じ関数を通す |

- **選択と札の姿の対応**(`CardMatchHand` が読む)

  | 選択 | 札の姿 |
  |---|---|
  | `HAND` | 手から浮いて待つ。空き枠が全部光る |
  | `HAND` + `carried` | 指に付いてくる。`landing` が枠を指していればそのくぼみに器で立ち、その枠だけ光る。砂術は `armed` で縁が光る |
  | `TARGETING` / `TARGETING_ALLY` で枠あり | その枠に器で立って待つ |
  | `TARGETING` / `TARGETING_ALLY` で枠なし(砂術) | 持ち上げた場所で構える |
  | `TURN_END` | 手札は動かない(札を使う選択ではない) |

- **予測**(`SpellForecast` の結果を駒へ出す)は `CardMatchForecast` が持ち、出したものを自分で消す
- **器で立っていた札から出した駒**は、`CardPlaceFx` が札のほどける場面を飛ばして、浮いた高さから落とす
- **引いて反転した駒**は `CardMatchPull` が回しきる。`unit_flipped` を受けた画面は、指で回した駒なら `CardFlipBeam` を呼ばない
- 演出の途中で札を持ったときは `CardMatchFastForward.run()` で終わりまで進めてから持つ
- 誘導対局の関門(`gate_*()`)は、持つ・枠を決める・狙う・反転する、のそれぞれの入口で通す
- 手番の移り・時間切れ・向きの変更では、持っている札・引いている駒を先に手から離す(`_put_all_down()`)。離さないと、指を上げた時点で古い位置の枠へ出る
- 絶えず動くものは描き直さない: 手札の札は止まっていれば位置も動かさず、ターン終了の板の日差しは1度描いた光を動かすだけにする

## 検査

`tools/tests/match_gesture_smoke.gd`(`check.sh`)が、本物の対局画面へマウスの動きを送り、出す・狙う・2段の対象・墓地の一覧・反転・攻撃・守護・
反転権・取り消し・手番と向きの変わり目を横と縦で確かめる。操作を足したら `_case_*` を1つ足す。
