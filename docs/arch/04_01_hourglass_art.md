# 4.1 砂時計の絵の置き場とpckの大きさ

砂時計の絵は**形の記述(SVG)をデータで持ち、実行時に描く**(10.19節)。絵としてpckへ入るのは砂術の模様だけで、
カードを1種足しても増えるのは文字のデータ(1種あたり数KB)だけになる。
unityroom向けのWeb配信ではpckのサイズがそのままロード時間に直結するため、**実行時に読まないファイルは
`.gdignore` を置いてGodotの管理外へ出す**(インポートもエクスポートもされなくなる)。

| ディレクトリ | 内容 | Godotの扱い |
|---|---|---|
| `data/hourglass_forms/{id}.tres` | **器の形・紋章・ガラスの寸法**(10.19節) | リソース |
| `assets/spells/{id}.png` | 砂術の模様の距離の絵 | インポートする |
| `assets/hourglasses/emblems/{id}.png` | カードのモチーフの白い影。プロフィールのアイコンと、固有演出の砂の像(`SandShape`)が使う。カードの紋章(`CardData.emblem`)は器の影から作るので、これを読まない | インポートする |

| クラス | 責務 |
|---|---|
| `HourglassSandTable`(`scripts/data/hourglass_sand_table.gd` + `data/hourglass_sands.tres`) | 絵のid → 砂の色(`sand`)と砂の質感(`texture`、任意)。器・札の面・画面の色・演出の砂粒が同じ1行を見る |

- **絵のidはカードのidそのもの**(別のカードの絵を借りない。借りると2枚が同じ姿になるため)
- **砂の質感は文字列で持つ**(grain / liquid / crystal / glow / stardust。無ければさらさら)。
  `.tres` へ整数で残る enum の並び替え事故(Pitfalls.md)を避けるため

**使わなくなった取り込み元も、すべて `.gdignore` で管理外に置く**。実行時に参照されておらず、pckへ入れる理由がない。
元データとしての価値はあるためファイル自体は残す。

| ディレクトリ | 内容 |
|---|---|
| `assets/hourglasses/sources/` `processed_backup/` `incoming/` | 砂時計が画像の絵だった頃の元データ。手元にだけあり、リポジトリには含めない(`.gitignore`) |
| `assets/backgrounds/incoming/` | 背景の生成元 |
| `assets/ui/incoming/` | UIパーツの生成元シート(フェーズ12でコード描画へ移行済み) |
| `assets/buttons/incoming/` | ボタンの生成元シート(同上) |

---

## 4.1.6 Web配信のロード時間(pckを小さく保つ)

unityroomはpckとwasmを**全部読み終えてから**ゲームが始まるため、pckの大きさが
そのまま起動待ちになる。wasm(37MB・gzipで約9.5MB)は公式テンプレートの固定費で
下げられないため、**削れるのはpckだけ**である。次を常に守る。

- **実行時に読まないディレクトリには必ず `.gdignore` を置く**。検証用の
  スクリーンショットを置く `scratchpad/` と `logs/` は、置き忘れると
  1枚0.8MBのPNGが丸ごとpckへ入る
- **テクスチャは非可逆(WebP)で取り込む**(`compress/mode=1`)。画質は `lossy_quality=0.65`〜0.85。
  砂術の模様の距離の絵だけは、輪郭が崩れるため可逆にする。圧縮の手間は最大(`project.godot` の
  `rendering/textures/webp_compression/compression_method=6`。見た目を変えずに約1割小さくなり、遅くなるのは取り込みだけ)。
  Web版のpckは Cloudflare Pages の1ファイル上限(25MiB)に収める
- **砂時計の絵と画面の背景は、画像で持たずに実行時に描く**(10.19節・10.24節)。カードを足してもpckはほとんど増えない
- **`tools/export_web.sh` は index.pck が前回より1MB以上増えたら止める**(前回の大きさは `tools/last_pck_size.txt`)。
  増えるのが分かっている回は `PCK_GROWTH_OK=1` を付ける。急増は気づいたときには配布物に入っているため

**ロスレスのctexはgzipでほとんど縮まない**ため、pckの数字がそのまま転送量になる。
wasmだけがgzipで1/4になる点と混同しないこと。

## BGMはpckへ入れず、実行時に取りに行く

BGM3曲は合計8.6MBあり、上の決まりを守ってもなおpckの7割を占める。**曲を短く切るのではなく、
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
| `CardPresetDecks`(`scripts/logic/card_preset_decks.gd`, static) | 用意されたデッキを「idと枚数の表」として持つ(基本セットの `PRESETS` と、弾の `TRIALS`。お試しの行だけ `pack` を持ち、`is_trial()` がこれで見分ける)。`face` は並びに立てる砂時計。30枚に足りない場合はコストの安い順に埋めるため、**表が古くなっても対局へ入れなくなることはない** |
| `CardPresetPicker`(`scripts/ui/card_preset_picker.gd`) | プリセットを選ぶモーダル。名前だけでは何のデッキか分からないため、狙いの一文を必ず添える |
| `CardMatchTutorial`(`scripts/ui/card_match_tutorial.gd`) | 誘導対局の進行そのもの。3つの盤面を順に組み(`_start_board()`)、台本の手の達成を `MatchState` のシグナルで判定する。いまどの段か(手を待つ・落ち着くのを待つ・説明中・勝ち・移り変わり・締め)は `Phase` が持つ。関門(`gate_*()`)・CPUの手(`cpu_action()`)の入口もここが持つ(判定の中身は `TutorialMoves`)。**言葉・印・スキップ・移り変わりは子の部品へ任せ、ここは「いつ・何を」だけを決める**。言葉は、攻撃と設置の演出の終わり(`strike_busy()` / `effects.placing()`)を待ってから替える。CPUの間合いは `cpu_delay()` が答え、`CardMatchCpu` はCPUのタイマーをこれで始める(文の長さに比例) |
| `TutorialVoice`(`scripts/ui/tutorial/tutorial_voice.gd`) | すなえると、その言葉・「つぎへ」・3つの点。枠を持たず `SandText` で直に書く。置き方は場所(`Place` = 対局中 / 結果)と向きから `plan_for()` が答え、決まった幅と高さに収まるまで字を縮める(`_fits()`)。台本の文の `[ ]` で囲んだ語を砂色、「体力」「攻撃力」を数字の丸の色にする。何を言うかは知らない |
| `TutorialMarks`(`scripts/ui/tutorial/tutorial_marks.gd`) | 押す所の水色の線と波・話題の数字と駒の砂色の線・指の通り道の砂粒(`SandGrains.stream()`)。足元の輪だけは `ground`(`CardMatchStage.floor_layer` の子)へ置き、駒より下に敷く |
| `TutorialFocus`(`scripts/ui/tutorial/tutorial_focus.gd`) | 台本の1手から、示す場所(`Spot`。足元 / 面 / ターン終了 / 丸 / 線)と指の通り道を答える。**いつ示すか**は `CardMatchTutorial` が決める。盤面ごとに作り直す |
| `TutorialParts`(`scripts/ui/tutorial/tutorial_parts.gd`, static) | その盤面で使わない部品を隠し、使わないくぼみを平らにする。`CardMatchScreen.refresh()` の最後に呼び、誘導対局を抜けるときに `restore()` で戻す。使う部品は台本の手の種類(`TutorialScriptData.uses()`)と始まりの局面から決め、盤面ごとの表を持たない |
| `TutorialPassage`(`scripts/ui/tutorial/tutorial_passage.gd`) | 次の盤面への移り変わり。残った駒を砂へ沈め、`CardMatchStage.flow()` で砂丘を流し、流れの半ばで盤面を組み替え(呼び出し側の `swap`)、着いたら次の駒を立てる |
| `Sunaeru`(`scripts/ui/tutorial/sunaeru.gd`) | すなえる本人。`HourglassVessel` の「サンド」に羽・輪・目を描き足した `Node2D`(原点は足元の中央)。`look_at_spot()`・`talk()`・`cheer()`。まばたき・浮き沈み・羽ばたきは位置と拡大と回転だけで動かし、描き直さない(毎コマの描き直しはWebでGLの番号を使い捨てるため) |
| `TutorialSkip`(`scripts/ui/tutorial/tutorial_skip.gd`) | 縦横とも画面の左下に出す字「スキップ」(`SandWord`)。押すと `ConfirmModal` で確かめ、`FunnelService` へ `tutorial_skip` を送ってから対局画面の「ホームへ戻る」と同じ経路で抜ける。`tutorial_done` は立てない |
| `TutorialMoves`(`scripts/logic/tutorial_moves.gd`) | 台本の1手を盤面の実際の駒・手札へ結びつける。台本の参照名 → `CardInstance` の表(`CardMatchTutorial` と共有)から、CPUの手(`cpu_action()`)・関門の判定(`allows_*()`)・出来事が台本の手の達成か(`played_unit()` / `matches_*()`)を答える。進行は持たない。盤面ごとに作り直す |
| `StageBoard`(`scripts/logic/stage_board.gd`, static) | `PuzzleStageData` の局面を `MatchState` へ写す。リーサルパズルと誘導対局が使う |
| `TutorialCpuStrategy`(`scripts/logic/tutorial_cpu_strategy.gd`) | `CardCpuStrategy`を継承するが貪欲法は呼ばず、`CardMatchTutorial.cpu_action()`へ委譲するだけの台本用の代役 |
| `HomeSunaeruHint`(`scripts/ui/home_sunaeru_hint.gd`) | 誘導対局を飛ばした人の最初のホームで、小さな板の隣で1行だけ話す `Sunaeru`。指す先(ルールブックのボタン)の真下へ飛んでくる。`HomeScreen.offer_sunaeru_hint()` が作り、出すかどうかは `Main._show_only()` が「ホームを開く前の `UiState.has_seen_home()` が偽で `has_done_tutorial()` も偽」から決める(別の控えは持たない)。ルールブックの押下・板の押下・ホームが隠れたときに消える |

**誘導対局の結果の画面の出口。**`CardMatchResult` が誘導対局のときだけ「ログ」「戻る」を隠し、板を「最初の関門へ」にする。押すと `CardMatchScreen.gate_pressed` が出て、`MatchFlow` が対局を捨てて関門の画面へ進む。誘導対局へ入った日(`UiState.first_play_date()`)は `Main._on_title_start_requested()` が初回だけ控える。

**始まりの体力を24から書き換える対局は、書き換えた直後に `CardMatchReset.adopt_hp()` を呼ぶ**(誘導対局・ソロモード・CPU戦の設定。能力の実演と画面の見かたは `CardMatchScreen._adopt_hp()` から。パズルは `CardMatchLog.adopt_hp()` だけ)。情報帯とログは `_begin_state()` の中で一度24を見ており、覚え直させないと差を被弾として出す。

**誘導対局は専用のモードを作らず、対局画面へ局面と台本を重ねるだけにする。**ルールは `MatchState` /
`MatchAction.apply()` をそのまま通す。専用モードを作ると、対局のルールが2箇所に分かれて食い違う余地が生まれる。

**台本は `TutorialScriptData`(Resource、`resources/tutorial/tutorial_script.tres`)が持つ**(GameDesign.md 18章)。
3つの始まりの局面(`boards`。リーサルパズルと同じ `PuzzleStageData`)と、両者の手を順に並べた `steps`。各手は
`stage`(何番目の盤面か)・`side`("a"/"b"/"info")・`kind`(play/attack/flip/flip_right/end_turn)・指示の文・
終えたときの説明(`done`)・話題の数字(`topic`)を持つ。**駒は枠番号ではなく参照名で指す**: 始めから置いてある駒は
`own<枠>` / `foe<枠>`、台本で出した駒は `ref` に付けた名前(置くくぼみはプレイヤーが選べるため)。
台本をコードへ書かないのは、カードの調整で成立しなくなったときに `.tres` だけを直せば済むようにするため。

- **1つの盤面が1つの `MatchState`。**`_start_board()` が後始末 → `_begin_state()` → `StageBoard.apply()` の順に組み、
  相手の上限HPを局面のHPへ揃える(溝が満ちた状態から始めるため)。続けて `CardMatchReset.adopt_hp()` を呼ぶ。自分の山札は空にして、2手番目に引く札を出さない
  (疲労は自分の手番の終わりに入るため、その前に勝って終わる)。`MatchInfoBand` は `hp_only` の間、名前とHPだけを出し、満ちた溝にひびを入れない。山札に入れるのは局面に出る駒だけにし、読み込む絵を減らす
- **最後以外の盤面の勝ちは `CardMatchFinale` の `Close.TUTORIAL` で締める。**砂金・ミッション・結果の画面・BGMの停止を通さず、
  体力の溝が割れきったところで `on_board_closed()` を呼ぶ。説明が残っていれば押すのを待ち、無ければそのまま次の盤面へ移る。
  最後の盤面だけが結果の画面へ進み、`CardMatchOutcome` は手数の下限を満たした対局として扱う
- **CPUの手は台本から出す**。`TutorialCpuStrategy` を `_cpu` に差し、既存の間合い(1手ずつ間を置く)をそのまま使う。
  CPUのターン終了も台本の手として持ち、砂が落ちた後の説明(`done`)を付けられるようにする。説明を読んでいる間は
  `cpu_waiting()` が真になり、読み終えたら `cpu_resumed` で指し直す
- **プレイヤーの操作は、台本の次の手と一致するものだけを通す**。手札・駒の選択と行動の確定、
  それぞれの入口で `CardMatchTutorial.gate_*()`(関門)を呼び、誘導対局の間だけ答えを返す。
  通常の対局(`ran_this_match` が偽)では常にtrueを返す
- **「つぎへ」が出ている間は、画面全体に敷いた透明な板(`_tap_area`)が押下を受ける**。「つぎへ」と「スキップ」はその手前に置く。
  説明が出た直後の短い間(`TAP_GUARD_SECONDS`)は受けない——操作の二度押しで、読む前に消えるため
- **相手の手の実況と、自分の番の2音は出さない**。`CardMatchTurnFeed` と `CardMatchScreen.hears_own_turn()` が `ran_this_match` を見て黙る
  (手番の流れはすなえるが言うため)
- **移り変わりの間も `MatchState` は1つずつ**。流れの半ば(前の盤面の物がすべて薄れた所)で `_start_board()` を呼び、着いて駒が立ってから次の言葉を出す。
  布・くぼみ・跡は地形の絵とは別の節なので、`CardMatchStage.flow()` が地形のシェーダーと同じ幅・同じ緩急で動かす
- 手順の番号は3つの盤面を通した `steps` の添字で、ファネルとスキップの記録に使う(GameDesign.md 22章)
- 成立は `tools/tests/tutorial_script_tests.gd`(台本の手を `MatchState` へ直接当て、すべて合法で、各盤面の最後の手で相手のHPが
  ちょうど0になる)と `tools/tests/tutorial_flow_smoke.gd`(対局画面を実際に動かし、印が示す場所だけを押して勝つ)が確かめる

**画面の合格基準は `tools/tests/tutorial_ui_audit.gd` が見る**(台本を最後まで指しながら、言葉が替わるたびに字の大きさ・重なり・見切れ・
相手の駒への掛かりを測る。途中で向きを替えて戻す)。

**`assets/mascot/mascot_avatar.png` はアカウントのアイコンとゲームの外(Discord・X)で使う絵**。誘導対局とホームは `Sunaeru` が描く。
生成元は `assets/mascot/sources/` に置き `.gdignore` で管理外にする。

**表情の差分は持たない**(口を描かないため。GameDesign.md 18章)。気持ちは跳ねる動きと目の向きで見せる。

**すなえるの言葉は相手の砂丘の右側へ書く**(`TutorialVoice._plan_board()`)。台本で相手の駒が立つのは枠1だけで、そこより右には何も立たない。
布の縁の模様が字に掛かると読みにくいため、縁より内側へ収める。
結果の画面が出そろったら(`ResultScene.settled`)、`_tutorial` を最前面へ移して `Place.RESULT` で締めの一言を話す。

**起きたことの説明は `Timer` で流さず、押すまで残す**(GameDesign.md 18章)。1秒程度で自動的に切り替えると読み切る前に消えるため。
