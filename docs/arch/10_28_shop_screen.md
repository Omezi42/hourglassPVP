# 10.28 ショップの画面と開封(GameDesign.md 21章)

`CardShopScreen` は `SandScreen`(10.24節)で、奥から 空 → 棚の物(`_counter`)→ 手前の砂 → 字、の順に重なる。
部品は `scripts/ui/shop/` に置く。品揃え・所有・抽選は10.8節。

## 姿

| 姿 | いつ | 奥の砂丘(面0) |
|---|---|---|
| `shop` | パック | 手前の砂の下に沈めてある |
| `shelf` | プレイマット・エモート・アイコン | 日の手前へせり上がり、見本を載せる |
| `unearth` | 開封 | 沈めてある |

**3つとも面は2枚で揃える。**板・器・見本は `ledge(0)`(面0と面1のあいだ)に置いたままにするため
(面の数が変わると、挟む場所の番号がずれる)。品種を替えたとき・開封へ入るときは `SandLand.travel()` で地形だけが動く。

## 棚

| クラス | 責務 |
|---|---|
| `SealedVessel` | 封をした砂時計(原点は足元の中央)。`tilt()`(傾ける)・`turned()`(返りきった)・`fall()`(落ちる)・`loosen()`(封が解ける)・`spill()`(底が抜ける)。**封はガラスと一緒に回す**(枠は回さない。対局の反転と同じ動き)。砂は下の部屋に入れておく(上にあると、返したときに落ちる砂が無い) |
| `PackSealPaint` | 封の撚り紐2本と封蝋。長さは器の高さに対する比 |
| `ShopPackStage` / `ShopPackTap` | 選んだ弾の器と、右の板の上に小さく立つほかの弾。入れ替えは弧を描く。弾が増えたら並びの幅を分け合う。縦は1つだけ出して横へ滑る |
| `ShopPackFacts` | 弾の名前・枚数・テーマ、確率の帯2本、レジェンド確定までの残り。値は `PackDefinition` をそのまま読む。細すぎて見えない帯のぶんは、いちばん長い帯から分ける |
| `ShopLineup` | 砂の「収録カード」。`AlmanacPiece`(10.27節)を `bare` にして並べ、持っていないものは埋もれた姿。並べるのは絵のある砂時計から、レアリティの高い順 |
| `ShopExhibit` | 選んだ品の見本。**名札は `TagSample`(中身は `MatchInfoBand`。アカウント画面と共用)、吹き出しは `EmoteBubble.paint()`、布は `SandMat` で、対局と同じ部品を使う**(見本のために別の絵を描くと、買う前と対局とで姿が食い違うため) |
| `ShopItemFacts` | 名前・説明・価格・購入後の残高 |
| `ShopShelf` / `ShopGood`(土台は `GoodPiece`) | 砂に並ぶ品。横は1段で収まらなければ横へ、縦は段に並べて縦へ送る。暗くするのは `ShopGood` の絵だけ(価格は読めるまま)。`GoodPiece` は絵と輪と下の1行だけを持ち、アカウント画面の一覧も同じものを並べる |
| `ShopMedal` | アイコンの紋章を丸い札として描く |
| `SandMat` | 砂に敷いた布。広げた1枚(`FLAT`)の上に描いた柄を、置く台形へ写す。色は `PlaymatLibrary` の `cloth` / `border` / `thread` |

- 弾の器の形は `tools/forms/pack_*.py` に書き、`PackDefinition.vessel` で引く。カードの器と同じ作り(10.19節)
- 小さい板の2行(「1パック / 100砂金」)は `SandSlab` の `Kind.SIDE` の `note`
- 残高は `SandMoney` を2つ並べる(`unit` で砂粒と砂金)。砂金の幅が変わると、砂粒の置き場所が `resized` で追う

## 開封

`PackDig` が進行、`DigPile` が山1つ、`DigLegend` がレジェンドの見せ場を持つ。`CardShopScreen._enter_dig()` が棚を引っ込めて
`unearth` の姿へ動かし、`closed` で戻す。最後のパックの「デッキへ」は、続けて `decks_requested` を出す。**抽選と保存は開く前に済んでいて、結果を見せるだけ。**

- `PackDig.behind`(器)と `sky`(日の色)は、画面が地形の層のあいだへ挟む。器は手前の砂の奥に立ち、使い終わると沈む
- 進行は `Step`(`SEALED` → `TURNING` → `DIG` ⇄ `BUSY` → `DONE`)。`BUSY` のあいだの押しは受けない。掘り出しは待たずに重ねられるので `DIG` のまま進み、レジェンドだけが `BUSY` にして、立ち上がり中の札(`_rising`)が無くなってから始める。`DONE` は、立ち終えていない札(`_unsettled`)が無くなったとき
- 封をした器は `GlassSwing`(10.24節)の角度で `SealedVessel.tilt()` を動かす。離した後に奇数回返り終えたところで `TURNING` へ進む。押しただけなら `_turn_vessel()` が半回転させ、どちらも `_run_out()` へ続く
- 払う動きは、画面と山の `gui_input` を同じ `_feel()` へ流し、指の横の動きを山の範囲で切って `DigPile.sweep()` へ渡す。`DigPile.cleared` が山の低さ・よけた向き・札の出ている高さを決め、`ENOUGH` を越えたら残りを `dig()` が続きから立てる
- 砂の山は `SandFoot` の `Part.PILE`(下の地形と同じ砂の色と模様で、左の斜面に日が当たる)。`grow` を0へ下げると平らになる
- 札は `CardTile`。切り抜きの中を下から上げて、砂から立って見せる。立ちきったら切り抜きを外す(触れて浮いた札が切れるため)
- **時を止めるのは `SandGrains.set_process(false)`**(粒の時計が進まなくなる)。集まる砂は `SandFigure`(10.10.4節)
- 地形を暗くするのは `SandView.light()`(その画面に貼った絵だけに掛かる)
- 見せ場のあいだは `DigLegend` が画面全体の押しを受け取る(ほかの山の上を押しても閉じられるように)
- 音は動きの節目ごとに鳴らす。秒は右の定数に合わせてある(`tools/build_sfx.py` の同じ意味の値と対)

| 節目 | 音 | 合わせる秒 |
|---|---|---|
| 封をした器が立つ | `STAND` → 立ちきったら器の鳴り(`play_vessel()`) | `PackDig.VESSEL_SECONDS` |
| ガラスが返る(指で横倒しを越えた・押した) | `FLIP`(ホーム・図鑑の砂時計と同じ動きなので同じ音) | |
| 返りきって砂が落ちる | 器の鳴り + `PACK_FALL` | `PackDig.FALL_SECONDS` |
| 封が割れて砂があふれる | `PACK_OPEN` | `PackDig.LOOSEN_SECONDS` |
| 山を払う | `DIG_BRUSH` | |
| エピックの山がふくらむ | `PILE_SWELL` | `PackDig.SWELL_SECONDS` |
| 札が砂を割って出る(レア以上は色の砂粒も) | `CARD_DIG`(+ `CARD_SPARK`) | `DigPile.RISE_SECONDS` |
| 札が立つ・レジェンドが列へ戻る | `CARD_STAND` | |
| 上限を超えた札が残高へ飛ぶ | `CARD_DUST` | `PackDig.FLIGHT_SECONDS` |
| レジェンド: 時が止まる → 砂が昇る → 立つ | `TIME_STOP` → `LEGEND_RISE` → `LEGEND` | `DigLegend.DARK_SECONDS`・`GATHER_SECONDS` |
| 棚で弾を選ぶ・買った品が届く | `PACK_PICK`・`GOODS` | `ShopPackStage.SWAP_SECONDS`・`ShopExhibit.HOP_SECONDS` |

`tools/tests/shop_ui_audit.gd` が、縦横の全部の面と、全レアリティを含む2パックを最後まで掘り出す流れを見る。
