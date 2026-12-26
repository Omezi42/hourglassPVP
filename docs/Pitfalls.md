# 開発時の落とし穴(Pitfalls)

実装・検証で繰り返し踏んだもの。**いずれも「エディタ実行やヘッドレステストでは再現せず、書き出した版や実機でだけ壊れる」種類**であり、知らずに作業すると同じ穴を掘り直す。**コードやシーンを触る前に一度読む。**新しく踏んだ穴はここへ足す(Architecture.md には書かない)。


### 検証の抜け (検証・ビルドの前に)

- **新しい `class_name` を持つスクリプトを追加した直後は `godot --headless --path . --import` を
  1度実行する。**`.godot/global_script_class_cache.cfg` へ登録されず、`--script` 起動が
  「Could not find type "..." in the current scope」で失敗する。`.godot/` はgit管理外のため、
  **新しいworktreeやpull直後も同じ状態になる。**このとき `run_tests.gd` はコンパイルに失敗したまま
  V5のテストだけ途中まで走り、**無関係なテスト名の付いたエラーを残して終了せずに固まる**
  (原因のテストがあるように見える)。`check.sh` は足りない `class_name` を見つけると自動で `--import` する
- **新しいworktreeの `--import` は本文用フォント(`ZenKakuGothicNew-Bold.ttf`)の取り込みで落ちることがある**(Segmentation fault)。
  取り込みが途中で止まり、テストは画像・フォントが読めないエラーを大量に出しながら固まる。本体の `.godot/imported/` と
  `uid_cache.bin` をworktreeの `.godot/` へ写してから `--import` し直す
- **`tools/tests/run_tests.gd` は `scripts/ui/` を読まないため、UIのパースエラーを検出できない。**
  UIを触ったら `--quit-after` での起動スモークまで回す
- **GUIのクリックはヘッドレスでは一切届かない**(`push_input` しても
  `gui_get_hovered_control()` は none のまま)。押下の確認は非ヘッドレスで行う
- **演出のスクリーンショットは `Engine.time_scale` を0.2程度へ落として撮る。**
  `get_viewport().get_texture().get_image()` + `save_png` は演出より実時間のコストが
  大きく、0.3秒程度の動きは撮り逃して「実装が効いていない」ように見える
- **指の操作を送る検査は、指を下ろしている間 `Engine.time_scale` を1へ戻し、1コマ待ってから押す。**早回しのままだと、
  PCが混んでコマが遅い回だけ指がのろく見え、隣の枠へ出る・押したと見なされない(`match_gesture_smoke.gd` の `_stop_haste()`)。
  時々しか落ちない検査は、`_process` に `OS.delay_msec(60)` を挟むと毎回落とせる
- **誘導対局は台本の手を `MatchState` へ当てるだけのテストでは壊れ方を拾えない。**すなえるが説明を出して「つぎへ」を
  待つ間にCPUが先に指し、台本が止まる不具合はそれで通ってしまった。対局画面・すなえるの言葉・台本用のCPUを実際に動かす
  `tools/tests/tutorial_flow_smoke.gd`(`check.sh` が回す)で確かめる
- **エクスポート済みpckに対しても回す**
  (`godot --headless --main-pack build/web/index.pck --script res://tools/tests/run_tests.gd`)。
  `.tres` が `.tres.remap` になることに起因するパス解決の差異は、これでしか出ない

- **終局と同時に走る後始末で、送信待ちの列を捨てない。**直前の手の送信中に押した投了は列で待っており、`OnlineMatch.stop()` が列を空にしていたため、投了の棋譜30局すべてで `surrender` が欠けていた。止めるのはポーリングだけにする

### データとコードの境目 (.tres・保存データを触る前に)

- **`CardEnums` の enum の並びは保存データである。**`.tres` は enum を整数で保存するため、
  途中へ値を挿入すると**既存のカードの効果・対象・トリガーが丸ごとずれる**。
  実際に `ADD_ATTACK` を `ADD_TOTAL` の隣へ入れたところ、エコーのドローが砂落としになり、
  スイープの全体除去が別の対象になった。**新しい値は必ず末尾へ足す。**
  並びの読みやすさより、保存済みの `.tres` との整合を優先する
- **`.tres` から読んだ `CardData` を書き換えない。**`load()` は同じインスタンスを返すため、
  対局中に書き換えるとその版の全対局(リプレイ・シミュレーションを含む)へ残る。
  キーワードの付与・消去は `CardInstance` 側の `granted_keywords` / `silenced` で持つ
- **`@export` の配列は `PackedStringArray` ではなく `Array[String]` にする。**
  エクスポート時のテキスト→バイナリ変換で **`PackedStringArray` の中身が丸ごと落ちる**。
  `.tres` には値が書かれているのに、書き出した版では空の配列になる。実際にリーサルパズルの
  `hand_ids` / `own_units` / `foe_units` がこれで空になり、**盤面にも手札にも砂時計が
  1つも無い状態で出荷した**。エディタ実行でもヘッドレステストでも再現せず、
  **pckに対してテストを回して初めて出る**(5章の `.remap` と同じ種類の穴)
- **カードは他のカードの絵を借りない。**形・砂の色・模様はすべてカードのidで引くため、借りると2枚が同じ姿になる。
  `hourglass_form_tests` が、形・砂の行・砂術の模様の書き忘れを落とす

### GDScript (GDScriptを書く前に)

- **型付き配列(`Array[String]`)を要求する関数へ untyped の `Array` を渡すと、
  実行時に関数ごと呼ばれない。**コンパイルは通り、その経路を通るまで気づけない。
  渡す値は生成側の戻り値の型まで揃える
- **ラムダは外側のローカル変数を値でキャプチャする。**シグナルの引数をラムダから
  外側の変数へ代入しても伝わらない。`Array` / `Dictionary` でラップして要素へ代入する
- **シグナルの引数の数と受け手の関数の引数の数がずれていても、`connect()` は通る。**emit の
  たびにエラーログが出て受け手が呼ばれないだけで、画面上は「後始末が走らない」ように見える。
  使わない引数も `_view: CardView` のように受け取る
- **static だけのクラスに `reload()` のような `Script` の組み込みメソッドと同じ名前の関数を作らない。**
  `ClassName.reload()` はその関数ではなく `GDScript.reload()` を呼び、**スクリプトを読み直して
  static var をすべて初期値へ戻す**。エラーは出ず、「外から代入した static var が効かない」ように見える
- **対局画面へたどれるスクリプト(`SandMove` や各カードの演出)に `static var` を置かない。**Godot は static var を持つ
  スクリプトを終了まで手放さないため、参照している対局画面まわりが丸ごと残り、**終了時に Segmentation fault で落ちる**
  (テストは「passed」と出た後なので `check.sh` は ALL OK のまま。`logs/check_all.log` の `Segmentation fault` で気づく)。
  控えは `SandShape` や `SandForms` のような、対局画面を参照しない小さなクラスに置く
- **配列の負の添字は末尾から数え、エラーにならない。**対局画面はプレイヤー(HPの器)を枠 -1 で表すため、
  `view_at(side, -1)` は**最後の枠の駒を返す**。枠を受け取る演出の処理では -1 を先に弾く
- **`var x := ProjectSettings.get_setting(...)` は Variant 推論の警告でコンパイルが落ちる**
  (警告がエラー扱いのため)。`var x: Variant = ...` と明示する

### Godotの挙動 (UI・シーン・音を触る前に)

- **`main.tscn` の画面はすべて起動時に `_ready()` が走る。**表示されていない画面も同じ。
  「その画面を見た」の印を `_ready()` で立てると起動した時点で立ってしまい、初回だけの分岐が
  黙って効かなくなる。印は `Main._show_only()` で実際に出したときに立てる
  (`tools/tests/first_launch_smoke.gd` が見張る)
- **`_init()` で `set_process(false)` しても、`_process()` を持つノードは準備ができたときに有効へ戻る。**止めておくなら `_ready()` で切る
- **`scale` を掛けた Control の `pivot_offset` を動かすと、表示位置もずれる。**拡大の起点が変わるため。
- **全面を覆う Control(既定の `MOUSE_FILTER_STOP`)の下では、マウスのボタンは `_unhandled_input` へ届かない。**
  `_gui_input` を持っていなくても受け止めた時点で処理済みになる。画面のどこで押しても効かせたい操作
  (対局画面の右クリックでの取り消し)は `_input` で受ける
  縦画面で中身ごと拡大する部品(図鑑のページ・モーダル)へめくり等の動きを付けるときは、軸を拡大の起点(左上)に揃える
- **`set_anchors_preset()` は「今の矩形を保つように」offsetを計算し直す。**コードで生成した
  直後(サイズ0)のノードへ使うと0サイズのまま固定され、何も描かれない。
  `anchor_right` / `anchor_bottom` への直接代入で設定する
- **コンテナの外の `Control` は、`size` を代入した時点の最小サイズで広がったまま縮まない。**
  モーダルの `CenterContainer` に `size` を入れてから中身の最小幅を縦向きへ狭めると、横の幅のまま残って
  パネルが中央からずれる(縦で初めて開いたときだけ起きる)。全面に置く箱は `anchor_right` / `anchor_bottom` で張る
- **`Control._draw()` は自分の子より背面に描かれる。**画面側で描いた線は子ノードに隠れる。
  手前に出したいものは独立したオーバーレイのノードにする
- **後から `add_child()` した子ほど手前に描かれる。**モーダル・暗幕は最後の子へ置く
- **コンテナの中身を作り直すときは、古い子を `remove_child()` してから `queue_free()` する。**`queue_free()` だけだと
  フレームの終わりまで古い子が列に残り、新しい子はその下へ並ぶ。その位置を掴んで動かすと
  **中身が欄の下へずれて枠からはみ出す**(1回開くうちに2回組み直す画面で起きる)
- **`Label.autowrap_mode` は `size` より先に立てる。**折り返しが無効なあいだ Label の
  最小幅は文章そのものの幅であり、`Control` はそれより小さくならない。後から折り返しを
  有効にしても既に広がった `size` は戻らず、狭い欄に置いた説明文どうしが重なる
- **コンテナ内で折り返す Label には `custom_minimum_size.x` を与える。**幅が決まる前に
  見積もった高さ(1文字ずつ折り返した高さ)がグリッドの行に残り、行が縦に伸びて後続が画面外へ出る
- **`MOUSE_FILTER_PASS` はイベントを背面の兄弟ではなく親へ渡す。**全面に敷いた
  `MarginContainer` より前の子は、ホバーを奪われて押せなくなる。**コンテナの既定は PASS** なので、
  親を IGNORE にしても中の `MarginContainer` が入力を受ける(誘導対局の帯が手札を塞いだ)
- **`ResourceLoader.exists()` は pck から除外した後も true を返すことがある**(実測)。
  ファイルの有無の判定には使えない。Web/デスクトップの分岐は `OS.has_feature("web")` で行う
- **`class_name` を持つ2つのスクリプトが、互いの const を const から参照してはいけない。**
  読み込みが循環して**起動したまま固まる**(エラーも出ない)。切り出した部品の const から
  `CardMatchScreen` の const を読むと踏む。参照は関数の中(実行時)へ移す
- **起動経路のスクリプトが `CardMatchScreen` の型を1つ書くと、対局画面まわり(約200本)が丸ごと起動の裏読み込みでコンパイルされる。**
  エラーは出ず、タイトルが数秒止まるだけ。生成器(`tools/gen_script_load_order.gd`)が見つけて `check.sh` を落とす。対局画面はパスで読む
- **対局画面の部品が `CardMatchScreen` を型で持つと、部品と画面が互いを参照する輪になり、どれか1本を読むと輪ごと1コマでコンパイルされる。**
  部品は `var _screen: Control` で受ける(`Control` 型でも未知のメンバはそのまま引ける)。`var x := _screen.state` は推論できずコンパイルが落ちるため、`var x: MatchState = _screen.state` と型を書く。生成器が輪を見つけて `check.sh` を落とす
- **パスで読んでいても、起動直後に実行される `load()` は1コマに固まる。**能力の実演(`CardEffectPreview`)は `show_card()` の後の `call_deferred` で対局画面を作っていたため、
  キーワード辞書が隠れたまま最初の項目を渡した時点で、`warm_up()` が分けて読む前に対局画面まわりが1コマで全部コンパイルされた(生成器では見つからない)。
  `tools/boot_stall_probe.gd` の warm_up のコマ数が数十に落ちたら疑う
- **`Main` の初めて触れたときに作る画面(`card_room_screen` など)は、比べるだけ・呼ぶだけでも作られる。**
  `_match_return_screen == puzzle_picker_screen` や対局後の `card_room_screen.reset_after_match()` が、
  開いてもいない画面を毎回組み立てる。作ったかどうかを見るときは裏の変数(`_puzzle_picker_screen`)を読む
- **角丸の外周点列は、重複した頂点を残したまま塗ってはいけない。**半径が辺の半分に達すると
  隣り合う2つの角が同じ中心を共有し、境目の頂点が重なる。この点列を
  `canvas_item_add_polygon()` へ渡すと、浮動小数点誤差しだいで
  **「Invalid polygon data, triangulation failed」でその面が黙って描かれなくなる**
  (HPバーの残量が12px以下になった瞬間に実際に出た。エディタ実行でも出るがログを
  見ていないと気づけず、幅によって出たり出なかったりする)。`UiPaint.rounded_rect_points()` /
  `chevron_left_points()` は `dedupe_ring()` を通してから返す。**円は
  `circle_points()` を使う**(4隅の弧の中心がすべて同一点へ縮退するため、
  角丸矩形を円として流用しない)
- **`.tscn` はテキストとして直接編集しない。**`tools/godot_apply_patch.gd` か
  一時ビルドスクリプト(適用後に削除)経由で更新する。ルートにスクリプトを持つシーンを
  再生成する際は `root.set_script()` を忘れない(忘れるとその画面が一切起動しなくなる)
- **Web版(サンプル再生)では `AudioServer.add_bus()` を使ってはいけない。**ブラウザ側のバスが
  誤った位置へ挿し込まれて送り先が輪になり、Masterから出口(スピーカー)への経路が消える。
  エラーは出ず、**Web版だけ全く鳴らなくなる**(デスクトップでは鳴る)。バスを足すときは
  `AudioServer.bus_count` を増やす(末尾へ正しく足される)
- **Web版のメモリはスマホのブラウザの上限(iOSのSafariで1GB前後)を前提にする。**超えると「問題が起きたため
  このWebページが再読み込みされました」と出てページごと落ちる(PCのブラウザでは再現しない)。wasmのヒープは一度
  広がると縮まないため、**一時的な確保の山もそのまま残る**。Web版の既定のサンプル再生は `AudioStream` を
  丸ごとPCMへ展開する(5分のステレオ曲で約100MB)ため、長い音源は `PLAYBACK_TYPE_STREAM` で鳴らす。
  全カードぶんの `Image` を同時に抱える処理も避ける
- **Web版では、ポリゴンを描き直すたびにGLのオブジェクト番号が使い捨てられ、JSのメモリが際限なく積み上がる。**
  Emscriptenは番号を再利用せず、バッファ・VAO・テクスチャなどの表をすべて最新の番号まで延ばす。
  `draw_polygon` / `draw_colored_polygon` / `draw_polyline` / `draw_arc` / `draw_circle`(`canvas_item_add_polygon` /
  `_polyline`)と角丸の `StyleBoxFlat` は1回ごとに約3個の番号を消費する(primitive・矩形・線・テクスチャ・文字は消費しない)。
  対局中に1戦で約20万個、**何戦か遊ぶとスマホで落ちる**(wasmのヒープもデスクトップの計測も増えないため気づけない)。
  **ポリゴン系の描画は必ず `ShapePaint`(三角形の primitive で描く)を通す。**`tools/check.sh` が直接呼び出しを見張る
- **`scripts/ui` で色を数字や `"#..."` で直書きしない。**画面ごとに色がずれる元になる。`UiPalette` の名前を使う。
  `tools/check.sh` が直書きの数を `tools/color_literal_limit.txt` の上限と比べ、増えたら落とす(減らしたら上限も下げる)
- **Web版は音源(`AudioStream`)ごとに音のデータをブラウザ側(`GodotAudio.samples`)へ登録し、音源が解放されても消さない。**
  鳴らすたびに `load()` し、鳴り終えて誰も持たなくなった音源は解放されるため、次の `load()` が別の音源として
  登録し直し、1戦で20MB以上積み上がる。`SoundBank` は読み込んだ音源を持ち続ける。メモリを測るときは、
  ヘッドレスのChromeに `--autoplay-policy=no-user-gesture-required` を付ける(音声が止まったままだと
  再生が終わらず、再生のたびに複製される音のデータが残って別の増え方に見える)
- **Web版は裏のタブへ回すとメインループごと止まる**(タイマーも `await` も進まない)。
  オンラインの心拍やポーリングは「止まっている間に相手側から状態を消される」前提で書き、
  戻ってきたときに自分の状態が消えていたら書き直す。端末どうしの時刻比較も時計のずれで壊れるため、
  古さの判定はFirestoreの `updateTime` / `readTime` のようなサーバー時刻同士で行う
- **Web版で `DisplayServer.clipboard_set()` を使わない。**中身は `navigator.clipboard.writeText()` だけで、
  iframe(unityroom)の中ではブラウザに拒否され、失敗も返らない(「コピーしました」と出て何も入っていない)。
  `TextCopy.copy()` を通す。デスクトップやローカルのブラウザでは通るため、手元の確認では気づけない
- **`get_document_meta()` は通信失敗でも「無いドキュメント」と同じ空の `fields` を返す。**それを土台に
  加算・追加して書くと残高や所有が空から上書きされ、`update_time` も空なので前提条件が付かず競合でも止まらない。
  read-modify-write では `AccountService.read_succeeded()`(code が200か404)を確かめてから書く

- **`MultiMesh` は `instance_count` で確保しただけでは中身が空にならない。**描画に送られるのは値を入れた所の近くだけで、
  残りは前に描いた物の値のまま描かれる(画面いっぱいの緑や黒になる。PCと、それまでに開いた画面によって出たり出なかったりする)。
  一部の粒だけを使うときは、確保した直後に全部の粒へ値を入れる(`SandGrains.clear()`)。ヘッドレスのテストでは分からない
- **シェーダーの関数に `light` / `fragment` / `vertex` の名前を付けない。**組み込みの処理関数と見なされ、
  「Function 'light' expects no arguments」でシェーダーごとコンパイルに失敗し、その絵が黙って描かれなくなる
- **Web版ではシェーダーを手放すとコンパイル結果も消える。**WebGL2はコンパイル済みの結果を保存できず、Godotのシェーダーキャッシュも働かない。
  先にコンパイルを済ませる目的で一度描いたシェーダーは、使う側が持ち続ける(デスクトップではディスクのキャッシュで2回目が速く、気づけない)
- **砂時計の絵で `shade_mat()` に左へ大きく傾いた定数の法線(`normalize(vec3(-0.3, 0.4, 0.8))` など)を渡すと、その部品が真っ黒に抜ける。**金属の映り込みの `pow(負の数, 2.0)` がコンパイル時に畳まれて NaN になり、NaN は後から上へ重ねた部品まで黒く塗りつぶす(画素ごとに変わる法線では起きない)。定数の法線は x を負にしないか、色を直接渡す
- **SVG の切り抜き(`clipPath`)の穴は、`clip-rule` ではなく `fill-rule="evenodd"` で開ける。**Godot の SVG の描画(ThorVG)は
  `clip-rule` を読まず、穴の無い形として黙って描く。ブラウザは `clip-rule` だけを見るため、両方で読む絵には2つとも書く
- **`#include` したファイルの中の `#ifdef` は、その include より前に `#define` したものだけを見る。**砂時計のガラスのシェーダーは `SAND_KIND` を include より上に置く

- **見出し用の明朝体(`UiFonts.display_font()`)を、プレイヤーの入力や運営が後から決める文字列へ使わない。**
  決まった見出しの文字だけに削ったサブセットのため、収録外の文字だけが本文用のゴシックへ落ち、
  1語の中で明朝とゴシックが混ざる(豆腐にはならないので気づきにくい)。カード案の名前・お題のような
  可変の文字列は本文用フォントで描く
- **✓ ✔ ★ ♪ などの記号や絵文字を画面の文字列へ書かない。**同梱の2フォントはどちらも字形を持たず豆腐(□)になる
  (→ はゴシックにはあるが明朝には無い)。印が要るときは `UiPaint.draw_emblem()` で描く

- **複数行の折り方(`SandText.paragraph()` / `head_rows()`)は1文に数ミリ秒かかる。**全件ぶんを開いたコマで計算すると止まる。
  並べる高さだけが要るなら `width_of()` の幅から行数を出し、折るのは見えるものを作るときにする
- **`_draw` / `_process` からファイルを読む関数(`AccountService` の所有の判定など)を呼ばない。**
  `AccountStore` は中身を持つのでファイルは読まないが、毎コマ走る処理の中で文字列や配列を組み直さない。
  **毎コマ動くのは動く部分だけの子ノードに分け、止まっている部分は変わったときだけ描く**
  (日の粒を全部毎コマ描き直していたホームは、分けただけで14ms→7msになった)

### 非ヘッドレスの静止画・動画キャプチャ(`--write-movie` / スクリーンショット) (撮影・録画の前に)

Discord用のカード画像・実演動画(10.14節)を作る過程で踏んだもの。

- **`--headless` では実際のピクセルが得られない。**`get_viewport().get_texture().get_image()`
  も `--write-movie` も、GPU(またはソフトウェアレンダラ)で実際に描画された結果を読むため、
  `--headless` を付けると空またはエラーになる。静止画・動画の撮影ツールはすべて
  通常起動(ウィンドウを開く)で実行する。**ビルドスクリプト(`export_web.sh`)が
  全工程を `--headless` で回す前提になっている場合、これらのツールはそこへ組み込まず
  別に持つ**
- **Windows版Pythonの標準出力はCRLFで返る。**`IDS=$(python script.py)` のように
  bashへ複数行の結果を渡すと、各行の末尾に `\r` が残ったまま単語分割される。
  この `\r` 付きの文字列を外部プログラム(Godot等)へパスとして渡すと、
  パスの解決自体が失敗し、しかも**エラーメッセージが「ディレクトリが開けない」
  のような一見無関係な内容になる**ため原因に気づきにくい。`tr -d '\r'` を通すか、
  コマンドライン引数を経由させずファイル内で相対パスとして直接開く
- **撮影の道具で対局画面の前の場面を飛ばす(`_opening.stop()`)と、手札が透明のまま残る。**`start_cpu_match()` が
  マリガンの前に手札を隠し、戻すのはマリガン画面が閉じる合図だけのため。盤面を組んだら `_hand.fade(true, 0.0)` を呼ぶ
- **同じ出力ディレクトリへ複数の `--write-movie` プロセスを重複して走らせると、
  互いに干渉して撮影が失敗する。**デバッグ中に起動したプロセスが完了(またはkill)する
  前に本番の一括実行を始めると、まったく同じ症状(大半のカードが0バイトで、
  最後に処理したものだけ正常)が起きる。バッチ処理の前に `tasklist` で
  Godotプロセスが残っていないことを確認する
- **`--write-movie` の解像度はウィンドウの大きさで、画面より大きくできない。**`--resolution 1080x1920`
  を渡しても画面の大きさ(1280x720)に丸められる。縦長の動画は SubViewport で組み、毎フレーム
  画像へ保存する(`tools/record_pv_vertical.gd`)。**720x1280 なら、SubViewport の絵を90度倒して
  1280x720 の録画にぴったり収め、切り出すときに `transpose` で戻せる**(`tools/fx_review/record.gd`)。
  窓の大きさだけを変えると、下が切れた横長の動画がエラーも出さずにできる。1080x1920のPNG保存は1枚約1秒かかるため、
  本数を撮るものは JPEG を `WorkerThreadPool` で並列に書く(`tools/shorts/short_film.gd`)。
  **Callable は `Image` の参照を持たない**ので、書き終わるまで変数で持っておく(持たないと空の画像になる)

### Node.js(Cloud Functions)側 (functions/ を触る前に)

- **`@napi-rs/canvas` はシステムに日本語フォントが1つも登録されていない前提で動く。**
  Cloud Functions(Linux)には日本語フォントが入っておらず、フォントを指定せずに
  `fillText()` すると**文字がすべて豆腐(□)になる**(実測で確認済み。10.6.1節の
  `SubViewport` のフォント解決と同種の問題がNode.js側にもある)。`GlobalFonts
  .registerFromPath()` で同梱フォントを明示的に登録してから使う
- **`functions/` の外にあるファイルはデプロイされない。**`firebase.json` の
  `functions.source` が `functions` ディレクトリだけを指すため、
  `assets/fonts/` のようなプロジェクトルート直下のファイルを参照しようとしても
  本番環境には存在しない。フォントのように実行時に要るファイルは `functions/` の
  中へコピーして持たせる
- **`firebase.json` の `functions.ignore` に `/` を含むパターンを書くと効かない。**firebase-tools は
  絶対パス全体と照合するため `data/card_art` は一致せず、黙って同梱される。フォルダ名だけ(`card_art`)で書き、
  デプロイ時の `packaged ... (N MB)` の値で効いたことを確かめる
- **手元の `firebase deploy --only functions` が `User code failed to load ... Timeout after 10000` で止まる。**
  `index.js` が読み込む `@napi-rs/canvas` などで、Windowsでの解析が10秒を超えるため。`FUNCTIONS_DISCOVERY_TIMEOUT=60` を付けて回す
- **`wrangler pages project create` は既定でWorkersへ回され、`Missing entry-point` で失敗する。**新しいPagesプロジェクトを作る
  初回だけ `--force` を付ける(以後の `pages deploy` には付けない)
- **Firestoreの「等価フィルタ + 別フィールドの`orderBy`」は複合インデックスが要る。**
  無いとクエリは400で失敗し、`FirestoreClient`は空配列を返すので「まだ記録がありません」に見える。
  そういうクエリを足したら `firestore.indexes.json` へ書き、`firebase deploy --only firestore:indexes` で反映する

### 触ってはいけないもの (テスト・データ操作の前に)

- **`user://` 配下の実データ(`card_decks.json` 等)に触らない。**過去に誤って削除する事故が
  発生している。テストで扱う場合は必ず「控える → 上書き → 検証 → 戻す」の往復にする

### 行数の上限 (ファイルへ足す前に)

- gdlint の `max-file-lines` が1000行。800行を超えたファイル(`card_view.gd` など)は**足す前に切り出す**
  (`_screen` 参照を持つ `RefCounted` へ分ける既存の流儀に従う)

---

