# 10.24 砂の画面の描き方(GameDesign.md 9章「共通のレイアウト規約」)

全画面が同じ1つの場所(空・日・砂丘)を共有し、画面ごとに背景を持たない。

## クラス

| クラス | 責務 |
|---|---|
| `SandPalette`(`scripts/ui/sand/sand_palette.gd`, staticのみ) | 「今日のカード」の砂の色から、空・板・砂・差し色を作る。色相と鮮やかさだけを借り、**明るさの段は定数で持つ**。鮮やかさは上限で切る。意味を持つ色(青・橙・赤・朱・水色・緑)はここの定数で、今日の色に影響されない。計算は OKLCH で行う(HSVの明度は色相によって見た目の明るさが変わり、字の読みやすさがそろわないため) |
| `SandScene`(`scripts/ui/sand/sand_scene.gd`) | 地形。画面は `SandPose`(日の位置と大きさ・地平線・手前の砂の高さ・砂丘の形)を渡すだけ。画面が替わると0.3秒で次の姿へ動く。`bare` にすると空を描かず砂の面だけになる(マリガンの札の段・始まりの場面の幕) |
| `SandFront` / `SandGround` / `SandFoot` | 手前の砂の面1枚 / 物が立つ砂の面の色と模様の組 / 器の足元の影と吹き寄せた砂 |
| `SandScreen`(`scripts/ui/sand/sand_screen.gd`) | 空・板・砂の画面の土台。奥から 空 → `middle` → 手前の砂 → `face`。継ぐ側は `_compose()` で部品を置く。`settle()` で地形を自分の姿にし、`hand_over(次)` で次の画面へ渡す |
| `SandLand` / `SandView` | 全画面で1つの地形(static)/ その絵を1つの画面に貼る。画面の数だけ絵を持たず、画面が替わっても地形がつながったまま動く。`SandView.ledge(i)` は i番目の面の手前・次の面の奥。そのうち `standing(i)` は、画面が替わるときに `middle` と一緒に薄れる(稜線に立つ器。砂に埋まる板は薄れないので `ledge(i)` へ直に置く)。`SandLand.move_disc()` は、開いている画面の日だけを動かす。対局と結果は上へ重なるため自分の `SandScene` を持つ。手前の砂の尾根を画面の値から作るときは `SandLand.set_crest()`(動かさずに姿だけ替える)と `mold()`(いまの地形もその場で替える。動かすあいだ毎コマ呼ぶ)。描く範囲は姿の `SandFront.top` のままなので、届きうるいちばん高い所を `top` に書いておく |
| `SandTap`(`scripts/ui/sand/sand_tap.gd`) | 押せる物の土台(`Button`)。乗る・押すの進みを尺で動かし、変わったら `felt` を出す。見た目は継ぐ側が描く |
| `GlassSwing`(`scripts/ui/glass_swing.gd`) | 首を軸に指へ付いて回るガラスの角度。つかんでいる間はばね、離すと重みのある振り子。`hold(tap, neck)` で `SandTap` につなぐか、`feel(event, neck)` へ入力を渡す。描くのは持ち主で、`lean()`(傾き)・`is_upturned()`(上下の部屋が入れ替わっているか)・`flow()`(首の砂)を読む。`TodayGlass`・`AlmanacGlass`・`PackDig` が使う |
| `SandWord` / `SandText` / `SandMoney` | 字だけの入口(「‹ 戻る先」など)/ 字の描き方(見出しの明朝・縦書き・折り返し・幅に収める。static)/ 砂金の残高 |
| `SandSlab`(`scripts/ui/sand/sand_slab.gd`) | 黒い板(`SandTap` を継ぐ)。主と小の2種。砂へ埋まる下端、乗ると2pxせり上がり押すと沈む動き、押せないときの字の沈みを持つ。`note` が板の中の説明、`tail` が右端の添え書き(「3/11」) |
| `SandGo`(`scripts/ui/sand/sand_go.gd`) | 板の端に嵌まった砂色の「いま押す1手」(「挑む」「保存する」)。押せないときは板に沈んだ色になり、理由の1行を添える |
| `SandGrains`(`scripts/ui/sand/sand_grains.gd`) | 砂粒。飛んで落ちる粒と、行き先のある粒の2種だけ。対局と画面の演出はすべてこれと `HourglassVessel` で描く |
| `SandTraces`(`scripts/ui/sand/sand_traces.gd`) | 砂の面に残る跡(波紋・轍・小山)。形は1度だけ描き、動かすのは値と濃さだけ |
| `SandStage`(`scripts/ui/sand/sand_stage.gd`) | 演出が使う道具の組(砂粒・跡・両者の砂の面)。場の駒と進行役が同じ組を持ち、座標はすべて画面の上の位置 |
| `SandLine`(`scripts/ui/sand/sand_line.gd`) | 空と砂へ直に置く1行の字。幅を超えるときは並びごと縮める |
| `SandGroove`(`scripts/ui/sand/sand_groove.gd`) | 砂の溜まった溝(体力・枚数・進み具合・天井)。減った砂が縁からこぼれる動きを持つ |
| `SandStrata`(`scripts/ui/sand/sand_strata.gd`) | 砂の地層の絵2枚(自分の明るい砂・相手の冷えた砂)。1度だけ描き、対局ログの1ターンが必要な高さだけ切り出して貼る。`mound()` は同じ絵から小さな砂の山を切り出し、倒れた器の下半分へかぶせる |
| `SandScroll`(`scripts/ui/sand/sand_scroll.gd`) | 砂の面の上の細いスクロールの棒 |

`SandPose` は Resource で、画面ごとに `resources/sand_poses/{画面}.tres` へ置く(数字をコードへ書かないため)。

## 画面の移り変わり

- `SandScreen.hand_over()` は、前の画面の字と物を0.12秒で薄れさせ、地形を0.3秒で次の姿へ動かし、次の画面を0.18秒で出す。次の画面は最初から押せる
- `SandScene.travel()` は前と次の値を両方シェーダーへ渡し、砂丘は進む向き(進む=左、戻る=右)へ流しながら入れ替え、日と手前の砂の高さは間の値で動かす。
  手前の面の数が違うときは、多いほうの奥の面が、いちばん手前の砂の下から出てくる(戻るときは沈む)
- 動いている途中で次へ押されたときは、着いてから続けて動く(地形が跳ばないように)
- **動き出すコマのうちに1度描く**(絵の大きさが変わると中身が消え、次のコマまで砂が抜けて見えるため)

## 速さの決まり

Web版は1コマの大半を画素の計算に使うため、次を守る。

- **地形は毎コマ描かない。**`SubViewport`(`UPDATE_ONCE`)で絵に控え、画面はその1枚を貼る。描き直すのは姿・色・画面の大きさが変わったときだけ。
  画面の移り変わりの0.3秒だけは毎コマ描く
- **地形のシェーダーは空・手前の砂・足元の3本に分ける。**1本にまとめるとコンパイルが0.9〜2.0秒かかり、分けると合わせて約0.75秒で、1コマに1本ずつ済ませられるため
- **器の足元(影と吹き寄せた砂)は、器ごとの小さな矩形で描く。**地形の側へ描くと、駒が動くたびに全画面を描き直すことになり、演出中に50ms以上止まるため
- **手番の明るさは、控えた絵に色を掛けて変える**(描き直さない)
- 字・数字・板・溝は、値が変わったときだけ `queue_redraw()` する
- **砂粒は1粒ずつ `draw_*` せず `MultiMesh` でまとめて描く。**同時に出す数は上限(`GRAIN_LIMIT`)で切り、超えたら古い粒から消す
- 多角形は `ShapePaint` / `ShapeCache` を通す(Pitfalls.md)
- 目安(内蔵GPUのWeb版・1280×720): 止まっているとき1コマ7ms以内、演出中の遅いほうから5%の位置で15ms以内。`tools/bench/match_bench.tscn`(本物の対局画面に両者6体・手札5枚)で測る。
  `python tools/bench/run_web_bench.py --export` が、書き出しプリセット `WebBench`(機能の印 `bench`。`run/main_scene.bench` で起動シーンを差し替える)を
  書き出し、手元のChromeで横と縦を1回ずつ動かして結果を出す。`--slow 4` でCPUを1/4に絞る。50msを超えたコマは、どの手で出たかを添える
  スマホのブラウザでの重さとメモリは未測定で、公開版へ出す前に測る
- **新しいシェーダーと粒の並びは、対局の最中に初めて使わない。**シェーダーは `Main.warm_up()`(`CardFaceArt.warm()` / `SandFigure.warm()`)、
  像の粒の並びは `HourglassPreload` → `SignatureLibrary.prepare()` が先に済ませる(初回のコマが50〜100ms止まるため)
