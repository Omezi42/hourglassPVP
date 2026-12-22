# 4.1 砂時計イラストの解像度と配置

砂時計の絵は**カードごとに1本のシェーダーで描き、ビルド前にPNGへ焼いて配る**(10.19節)。
unityroom向けのWeb配信ではpckのサイズがそのままロード時間に直結するため、**実行時に読まないファイルは
`.gdignore` を置いてGodotの管理外へ出す**(インポートもエクスポートもされなくなる)。

| ディレクトリ | 内容 | Godotの扱い |
|---|---|---|
| `assets/hourglasses/overrides/{id}/state_*.png` | **実行時に読む砂時計の絵**(3状態)。`resources/shaders/hourglasses/{id}.gdshader` から焼いたもの。動く絵の層(`frame_*` / `back_*`)も同じ場所 | インポートする |
| `assets/hourglasses/emblems/{id}.png` | **カード固有の紋章**。白のシルエット192px | インポートする |
| `assets/hourglasses/emblems/sources/` | 紋章の取り込み元SVG(icooon-mono) | `.gdignore` + `.gitignore` |
| `assets/hourglasses/processed/{id}/` | 画像の絵だった頃の参考用の絵。Discord用の画像とすなえるの絵の土台に使う。**実行時には読まない** | `.gdignore` で無視 |
| `assets/hourglasses/sources/` `processed_backup/` `incoming/` | 画像の絵だった頃の生成元 | `.gdignore` で無視 |

紋章のPNGは `tools/build_emblem_icons.gd` がSVGから焼き直す。カードを追加したら、
モチーフのSVGを `sources/{id}.svg` へ置いてこれを1度回す。

| クラス | 責務 |
|---|---|
| `HourglassSandTable`(`scripts/data/hourglass_sand_table.gd` + `data/hourglass_sands.tres`) | 絵のid → 砂の色(`sand`)と砂の質感(`texture`、任意)。シェーダー・手札の光だまり・共通のガラスが同じ1行を見る |
| `HourglassArt`(`scripts/logic/hourglass_art.gd`, staticのみ) | 焼いた絵を読んで `Texture2D` として配る。焼いた絵が無いid(砂術)は null。`SoundBank` と同じ「Autoloadを使わずstaticで持つ」流儀 |

- **`CardData.icon_upright` などはプロパティの getter で、`.tres` は絵への参照を持たない。**
  絵のidはカードのidそのもの(`art_id` で別の絵を借りるのは砂術だけ。借りると2枚が同じ姿になるため)
- **砂の質感は文字列で持つ**(grain / liquid / crystal / glow / stardust。無ければさらさら)。
  `.tres` へ整数で残る enum の並び替え事故(Pitfalls.md)を避けるため

## コード描画の絵の取り込み(10.19節)

`overrides/{id}/` の焼いた絵(state・frame・back)は**キャンバス(400x532)の半分の 200x266 で焼き**、非可逆のWebP・画質0.65で取り込む(焼く道具が `.import` を置く)。
場の駒・図鑑の動く絵は高さ224で描き、手札・詳細はそれより小さいため、半分でも原寸と見分けが付かない。
取り込み後は1種あたり約50KBで、全101種で約10MB。半分にするのは、全カード×3状態の絵がGPUに常駐し、
原寸ではスマホのブラウザのメモリ上限に届くため。
焼いた絵が描き手(シェーダー・共通の部品・表の行)と食い違っていないかは、`tools/check_hourglass_bake.py` が
`tools/hourglass_bake_manifest.json` のハッシュで確かめる(check.sh)。

同じ理由から、**砂時計以外の取り込み元(`incoming/`)もすべて `.gdignore` で管理外に置く**。
下記はいずれも実行時に参照されておらず(`assets/ui/`・`assets/buttons/` に残る記述は
コード描画で色をサンプリングした出所を示すコメントのみ)、pckへ入れる理由がない。
元データとしての価値はあるためファイル自体は残す。

| ディレクトリ | 内容 |
|---|---|
| `assets/backgrounds/incoming/` | 背景の生成元(本番は `processed/{画面}/background.png`) |
| `assets/ui/incoming/` | UIパーツの生成元シート(フェーズ12でコード描画へ移行済み) |
| `assets/buttons/incoming/` | ボタンの生成元シート(同上) |

この整理により、インポート済みデータ(pckに入るリソースの目安)は約124MBから約17MBになった。
残る大半は画面背景4枚(約10MB)で、これも表示サイズに対して解像度が過大な可能性があるが、
砂時計と違って全画面に敷くため縮小の判断は別途行う。

---

## 4.1.6 Web配信のロード時間(pckを小さく保つ)

unityroomはpckとwasmを**全部読み終えてから**ゲームが始まるため、pckの大きさが
そのまま起動待ちになる。wasm(37MB・gzipで約9.5MB)は公式テンプレートの固定費で
下げられないため、**削れるのはpckだけ**である。次の3つを常に守る。

- **実行時に読まないディレクトリには必ず `.gdignore` を置く**。検証用の
  スクリーンショットを置く `scratchpad/` と `logs/` は、置き忘れると
  1枚0.8MBのPNGが丸ごとpckへ入る(実際に12MB分が入っていた)
- **テクスチャは非可逆(WebP)で取り込む**(`compress/mode=1`)。砂時計・紋章は
  `lossy_quality=0.65`、紋章は0.85、背景は0.75。圧縮の手間は最大(`project.godot` の
  `rendering/textures/webp_compression/compression_method=6`。見た目を変えずに約1割小さくなり、遅くなるのは取り込みだけ)。
  Web版のpckは Cloudflare Pages の1ファイル上限(25MiB)に収める必要があり、増えるのは主に砂時計の絵のため
- **砂時計の絵は半分の大きさで焼く**(4.1節)。1種あたり約50KBで、カードを1種足すごとにここが増える
- **背景は1920x1080を覆う最小サイズまで縮める**。基準解像度は1280x720であり、
  2752x1290のような原寸をそのまま持つ理由がない
- **`tools/export_web.sh` は index.pck が前回より1MB以上増えたら止める**(前回の大きさは `tools/last_pck_size.txt`)。
  増えるのが分かっている回は `PCK_GROWTH_OK=1` を付ける。急増は気づいたときには配布物に入っているため

**ロスレスのctexはgzipでほとんど縮まない**ため、pckの数字がそのまま転送量になる。
wasmだけがgzipで1/4になる点と混同しないこと。

## BGMはpckへ入れず、実行時に取りに行く

BGM3曲は合計8.6MBあり、上の3点を守ってもなおpckの7割を占める。**曲を短く切るのではなく、
起動を待たせないようにする**ことで解決する。

- Webプリセットの `exclude_filter` に `assets/bgm/*` を入れ、pckから外す
  (**`export_presets.cfg` はエディタが書き出すたびにフィルタを空へ書き戻す**。
  実際に2度これが起きて、pckが4.1MBから15MBへ膨らみ、同時に
  `data/discord_webhook.txt` が落ちて募集通知が飛ばなくなった。
  **人が確認する運用では防げないため、`tools/export_web.sh` が書き出しの直前に
  `tools/ensure_export_filters.py` でフィルタと `export_path` を揃え直し、
  書き出した後に `tools/verify_web_pck.gd` でpckの中身を名指しで検査する**)
- **本番のpckからは `tools/` を丸ごと外す**(実行時に `res://tools/` を読むコードが無く、テスト・撮影・生データで約0.7MBあるため)。
  ただしテストのスクリプトはpckの中に要るため、`tools/` を残した検査用プリセット `WebCheck`(`build/web_check/index.pck`)も
  書き出し、`run_tests.gd` と `matchmaking_live_test.gd` はそちらへ回す。本番のpckは `tools/verify_web_pck.gd` を
  **ディスクのパスで渡して**中身を調べ、`res://tools/` や BGM が1つでも入っていれば落とす
  (検査用と本番は `tools/` の有無だけが違う。`.remap` の差異は検査用で拾える)
- **エディタの書き出し先も `build/web/index.html` へ揃える。**unityroomへ上げるのは
  `index.pck` 1つだけなので、別名のpckが並んでどちらを上げるのか迷う状態を作らない
- **Discordのお知らせ用に作る画像・GIFは `assets/` の下へ出さない**
  (`tools/discord/out/`。`.gdignore` 済み)。`assets/mascot/` へ置いていた頃は
  Godotがそれらをインポートし、告知用のバナーやカード画像がpckへ入っていた
- `MusicPlayer` は、Web版では `res://` を試さずに `HTTPRequest` で
  `https://cdn.jsdelivr.net/gh/Omezi42/hourglassPVP@main/assets/bgm/{曲}.ogg` を取得し、
  `AudioStreamOggVorbis.load_from_buffer()` で鳴らす

**置き場所をリポジトリそのもの(jsDelivr経由)にしているのは、unityroomへ上げるのが
`index.pck` だけだからである。**`index.html` の隣へ素のoggを置く形は、その追加ファイルが
配信されないため使えない。jsDelivrは `Access-Control-Allow-Origin: *` を返すため、
unityroomのオリジンからでも読める(実測で確認済み)。

> **この方式は「リポジトリを公開のまま保つ」ことが前提になる。**非公開にすると
> CDNが404を返し、BGMだけが鳴らなくなる(ゲーム自体は動く)。

**この方式が成立するのは、BGMがもともとすぐには鳴らないから**である。ブラウザの自動再生制限で
最初のクリックまで再生を保留しており(9章)、その間にダウンロードが終わる。取得に失敗しても
無音のまま対局は成立するので、エラーで止めない。

**デスクトップ側は `res://` から読む経路をそのまま残す**(`exclude_filter` はWebプリセット
だけのもの)。判定は `OS.has_feature("web")` で行う。`ResourceLoader.exists()` は
pckから除外した後も true を返すことがあり、有無の判定には使えない(実測)。

`tools/balance/` のシミュレーション結果(1.1MB)も実行時に読まないため同様に除外する。

---

## 4.1.5 はじめてのプレイ(GameDesign.md 18章)

| クラス | 責務 |
|---|---|
| `CardPresetDecks`(`scripts/logic/card_preset_decks.gd`, static) | プリセット3つを「idと枚数の表」として持つ。30枚に足りない場合はコストの安い順に埋めるため、**表が古くなっても対局へ入れなくなることはない** |
| `CardPresetPicker`(`scripts/ui/card_preset_picker.gd`) | プリセットを選ぶモーダル。名前だけでは何のデッキか分からないため、狙いの一文を必ず添える |
| `CardMatchTutorial`(`scripts/ui/card_match_tutorial.gd`) | 誘導対局の進行そのもの。3つの盤面を順に組み(`_start_board()`)、台本の手の達成を `MatchState` のシグナルで判定する。関門(`gate_*()`)・CPUの手(`cpu_action()`)の入口もここが持つ(判定の中身は `TutorialMoves`)。CPUの間合いは `cpu_delay()` が答え、`CardMatchCpu` はCPUのタイマーをこれで始める(文の長さに比例) |
| `TutorialBand`(`scripts/ui/tutorial_band.gd`) | すなえるの帯(立ち絵・文・「つぎへ」・3つの点)。縦横とも自分の情報帯の場所へ置き、台本の文の `[ ]` で囲んだ語を琥珀にする。何を言うか・いつ進めるかは `CardMatchTutorial` が決める |
| `TutorialParts`(`scripts/ui/tutorial_parts.gd`, static) | その盤面で使わない部品を隠す。`CardMatchScreen.refresh()` の最後に呼び、誘導対局を抜けるときに `restore()` で戻す。使う部品は台本の手の種類(`TutorialScriptData.uses()`)から決め、盤面ごとの表を持たない。手札と行動の列を隠すときは、`MatchBackdrop.show_shadows()` で落ち影も一緒に消す |
| `TutorialSkip`(`scripts/ui/tutorial_skip.gd`) | 画面の左下の端に固定して出す「スキップ」(GameDesign.md 18章)。押すと `ConfirmModal` で確かめ、`FunnelService` へ `tutorial_skip` を送ってから対局画面の「ホームへ戻る」と同じ経路で抜ける。`tutorial_done` は立てない |
| `TutorialFocus`(`scripts/ui/tutorial_focus.gd`) | 誘導対局で光らせる場所(操作を求める輪郭・話題の数字)を、台本の1手から対局画面の矩形へ写す。**いつ光らせるか**(説明を読んでいる間は消す等)は `CardMatchTutorial` が決め、ここは場所だけを答える。盤面ごとに作り直す |
| `TutorialMoves`(`scripts/logic/tutorial_moves.gd`) | 台本の1手を盤面の実際の駒・手札へ結びつける。台本の参照名 → `CardInstance` の表(`CardMatchTutorial` と共有)から、CPUの手(`cpu_action()`)・関門の判定(`allows_*()`)・出来事が台本の手の達成か(`played_unit()` / `matches_*()`)を答える。進行は持たない。盤面ごとに作り直す |
| `StageBoard`(`scripts/logic/stage_board.gd`, static) | `PuzzleStageData` の局面を `MatchState` へ写す。リーサルパズルと誘導対局が使う |
| `TutorialCpuStrategy`(`scripts/logic/tutorial_cpu_strategy.gd`) | `CardCpuStrategy`を継承するが貪欲法は呼ばず、`CardMatchTutorial.cpu_action()`へ委譲するだけの台本用の代役 |
| `SunaeruPortrait`(`scripts/ui/sunaeru_portrait.gd`) | 指示の帯の左端に置くすなえるの立ち絵。**絵を持つだけのノード**にし、何を言うかは `CardMatchTutorial` が持つ |
| `HomeSunaeruHint`(`scripts/ui/home_sunaeru_hint.gd`) | 誘導対局を飛ばした人の最初のホームに出す吹き出し(立ち絵 + 1行)。指す先(ルールブックのボタン)の真下へ置き、三角の先端を `ShapePaint` で描く。`HomeScreen.offer_sunaeru_hint()` が作り、出すかどうかは `Main._show_only()` が「ホームを開く前の `UiState.has_seen_home()` が偽で `has_done_tutorial()` も偽」から決める(別の控えは持たない)。ルールブックの押下・吹き出しの押下・ホームが隠れたときに消える |

**誘導対局の結果パネルの出口。**`CardMatchResult` が誘導対局のときだけ「ログ」「ホームへ」を隠し、主ボタンを `expedition_pressed` にする。`CardMatchBuild` が `CardMatchScreen.expedition_pressed` へ中継し、`Main._on_tutorial_expedition_requested()` が対局を捨てて `UiState.mark_home_seen()` のうえ `solo_map_screen.open_in(false)` を出す。誘導対局へ入った日(`UiState.first_play_date()`)は `Main._on_title_start_requested()` が初回だけ控える。

**誘導対局は専用のモードを作らず、対局画面へ局面と台本を重ねるだけにする。**ルールは `MatchState` /
`MatchAction.apply()` をそのまま通す。専用モードを作ると、対局のルールが2箇所に分かれて食い違う余地が生まれる。

**台本は `TutorialScriptData`(Resource、`resources/tutorial/tutorial_script.tres`)が持つ**(GameDesign.md 18章)。
3つの始まりの局面(`boards`。リーサルパズルと同じ `PuzzleStageData`)と、両者の手を順に並べた `steps`。各手は
`stage`(何番目の盤面か)・`side`("a"/"b"/"info")・`kind`(play/attack/flip/flip_right/end_turn)・指示の文・
終えたときの説明(`done`)・光らせる数字(`topic`)を持つ。**駒は枠番号ではなく参照名で指す**: 始めから置いてある駒は
`own<枠>` / `foe<枠>`、台本で出した駒は `ref` に付けた名前(出す台座はプレイヤーが選べるため)。
台本をコードへ書かないのは、カードの調整で成立しなくなったときに `.tres` だけを直せば済むようにするため。

- **1つの盤面が1つの `MatchState`。**`_start_board()` が後始末 → `_begin_state()` → `StageBoard.apply()` の順に組み、
  相手の上限HPを局面のHPへ揃える(器が満ちた状態から始めるため)。自分の山札は空にして、2手番目に引く札を出さない
  (疲労は自分の手番の終わりに入るため、その前に勝って終わる)。`PlayerInfoBar` は `hp_only` の間、満ちた器にひびを入れない。山札に入れるのは局面に出る駒だけにし、読み込む絵を減らす
- **最後以外の盤面の勝ちは `CardMatchFinale` の `Close.TUTORIAL` で締める。**砂金・ミッション・結果パネル・BGMの停止を通さず、
  器が砕けきったところで `on_board_closed()` を呼ぶ。説明が残っていれば押すのを待ち、無ければそのまま次の盤面へ暗転する。
  最後の盤面だけが従来の結果パネルへ進み、`CardMatchOutcome` は手数の下限を満たした対局として扱う
- **CPUの手は台本から出す**。`TutorialCpuStrategy` を `_cpu` に差し、既存の間合い(1手ずつ間を置く)をそのまま使う。
  CPUのターン終了も台本の手として持ち、砂が落ちた後の説明(`done`)を付けられるようにする。説明を読んでいる間は
  `cpu_waiting()` が真になり、読み終えたら `cpu_resumed` で指し直す
- **プレイヤーの操作は、台本の次の手と一致するものだけを通す**。手札・駒の選択と行動の確定、
  それぞれの入口で `CardMatchTutorial.gate_*()`(関門)を呼び、誘導対局の間だけ答えを返す。
  通常の対局(`ran_this_match` が偽)では常にtrueを返す
- **「つぎへ」が出ている間は、画面全体に敷いた透明な板(`_tap_area`)が押下を受ける**。「スキップ」はその手前に置く。
  説明が出た直後の短い間(`TAP_GUARD_SECONDS`)は受けない——操作の二度押しで、読む前に消えるため
- **手番の切り替わりの「あなたの番」・「対局開始」の幕は出さない**(GameDesign.md 9章)。`CardMatchScreen._on_turn_started()`
  が `ran_this_match` を見て分岐する。手番の流れはすなえるの帯が案内するため
- 光らせるのは台本の次の手が指す1か所(駒を選んで相手を押す手・反転・反転権は2段階)。`mouse_filter` は IGNORE の枠だけを描く。
  説明中の数字の光は `CardMatchGeometry` から位置を取り、輪郭とは色を分ける。どちらも帯より手前の `_rings` に描き、画面の内側へ収める
- 手順の番号は3つの盤面を通した `steps` の添字で、ファネルとスキップの記録に使う(GameDesign.md 22章)
- 成立は `tools/tests/tutorial_script_tests.gd`(台本の手を `MatchState` へ直接当て、すべて合法で、各盤面の最後の手で相手のHPが
  ちょうど0になる)と `tools/tests/tutorial_flow_smoke.gd`(対局画面を実際に動かす)が確かめる

**すなえるの絵は `assets/mascot/mascot_avatar.png` 1枚だけを実行時に読む**(GameDesign.md 18章)。
生成元(`tools/build_mascot.py` の出力する原寸とDiscord用のプレビュー)は
`assets/mascot/sources/` へ移し `.gdignore` で管理外に置く。表示は96px程度のため、
取り込みは非可逆(WebP)にする(4.1.6節)。

**表情の差分は持たない。**口を描かない設計(GameDesign.md 18章)のため差分を作る余地が薄く、
1枚で足りる。段階が進んだときの反応は、絵の差し替えではなく**跳ねる動き**で見せる。

**帯は縦横とも自分の情報帯の場所(卓と手札のあいだ)へ置く。**誘導対局では自分の情報帯を出さないため空いており、卓も駒も覆わない。
結果パネルが出るときだけ、`_tutorial` を最前面へ移して帯をパネルの下へ下げる(締めの一言を読めるようにするため)。

**説明は `Timer` で流さず、押すまで残す**(GameDesign.md 18章)。1秒程度で自動的に切り替えると読み切る前に消えるため。
