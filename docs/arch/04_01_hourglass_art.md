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
| `CardPresetDecks`(`scripts/logic/card_preset_decks.gd`, static) | プリセット3つを「idと枚数の表」として持つ。30枚に足りない場合はコストの安い順に埋めるため、**表が古くなっても対局へ入れなくなることはない** |
| `CardPresetPicker`(`scripts/ui/card_preset_picker.gd`) | プリセットを選ぶモーダル。名前だけでは何のデッキか分からないため、狙いの一文を必ず添える |
| `CardMatchTutorial`(`scripts/ui/card_match_tutorial.gd`) | 誘導対局の台本の進行そのもの。台本の手を1つずつ`MatchState`のシグナルで達成を判定し、関門(`gate_*()`)・CPUの手(`cpu_action()`)の入口もここが持つ(判定の中身は `TutorialMoves`)。手順の番号(`_funnel_number()`)は、`auto` の手を直前の手順へ畳んだ番号で、ファネルとスキップの記録に使う。`auto` のプレイヤーのターン終了は読み終えた後に `_auto_end_turn()` が指す。**言葉・印・スキップは子の部品へ任せ、ここは「いつ・何を」だけを決める**。文が替わると `_refresh()` が印を付け、`_process()` が攻撃と設置の演出の終わり(`strike_busy()` / `effects.placing()`)を待って `_speak()` する。勝って終わると `ResultScene.settled` を待ち、`Place.RESULT` で最後の手の `done` を話す。相手の使わないくぼみは `_level_pits()` が平らにし、`reset_for_new_match()` で戻す。CPUの間合いは `cpu_delay()` が答え、`CardMatchScreen` はCPUのタイマーをこれで始める(予告の文の長さに比例) |
| `TutorialVoice`(`scripts/ui/tutorial/tutorial_voice.gd`) | すなえると、その言葉・「つぎへ」・進み具合の点。枠を持たず `SandText` で直に書く。置き方は場所(`Place` = 引き直し / 対局中 / 結果)と向きから `plan_for()` が答え、決まった幅と高さに収まるまで字を縮める(`_fits()`)。何を言うかは知らない |
| `TutorialMarks`(`scripts/ui/tutorial/tutorial_marks.gd`) | 押す所の水色の線と波・話題の数字の砂色の線・指の通り道の砂粒(`SandGrains.stream()`)。足元の輪だけは `ground`(`CardMatchStage.floor_layer` の子)へ置き、駒より下に敷く |
| `TutorialFocus`(`scripts/ui/tutorial/tutorial_focus.gd`) | 台本の1手から、示す場所(`Spot`。足元 / 面 / ターン終了 / 丸 / 線)と指の通り道を答える。**いつ示すか**は `CardMatchTutorial` が決める。`watch()` のたびに作り直す |
| `Sunaeru`(`scripts/ui/tutorial/sunaeru.gd`) | すなえる本人。`HourglassVessel` の「サンド」に羽・輪・目を描き足した `Node2D`(原点は足元の中央)。`look_at_spot()`・`talk()`・`cheer()`。まばたき・浮き沈み・羽ばたきは位置と拡大と回転だけで動かし、描き直さない(毎コマの描き直しはWebでGLの番号を使い捨てるため) |
| `TutorialSkip`(`scripts/ui/tutorial/tutorial_skip.gd`) | 画面の左下の字「スキップ」(`SandWord`)。押すと `ConfirmModal` で確かめ、`FunnelService` へ `tutorial_skip` を送ってから対局画面の「ホームへ戻る」と同じ経路で抜ける。`tutorial_done` は立てない。縦では隠し、メニューの項目(`CardMatchMenu.skip_item`)が `request_skip()` を呼ぶ。誘導対局の間は `CardMatchScreen` が投了のボタンを出さない |
| `TutorialFacts`(`scripts/ui/tutorial/tutorial_facts.gd`) | 段階を終えたときの一言へ差し込む実際の数値の文。台本の参照名 → `CardInstance` の表から組むだけの static。攻撃の結果だけは信号を数える必要があるため `CardMatchTutorial` に残す |
| `TutorialMoves`(`scripts/logic/tutorial_moves.gd`) | 台本の1手を盤面の実際の駒・手札へ結びつける。台本の参照名 → `CardInstance` の表(`CardMatchTutorial._refs` と共有)から、CPUの手(`cpu_action()`)・関門の判定(`allows_*()`)・出来事が台本の手の達成か(`played_unit()` / `matches_*()`)を答える。進行は持たない。`watch()` のたびに作り直す |
| `TutorialCpuStrategy`(`scripts/logic/tutorial_cpu_strategy.gd`) | `CardCpuStrategy`を継承するが貪欲法は呼ばず、`CardMatchTutorial.cpu_action()`へ委譲するだけの台本用の代役 |
| `HomeSunaeruHint`(`scripts/ui/home_sunaeru_hint.gd`) | 誘導対局を飛ばした人の最初のホームで、小さな板の上から1行だけ話す `Sunaeru`。指す先(ルールブックのボタン)の真下へ飛んでくる。`HomeScreen.offer_sunaeru_hint()` が作り、出すかどうかは `Main._show_only()` が「ホームを開く前の `UiState.has_seen_home()` が偽で `has_done_tutorial()` も偽」から決める(別の控えは持たない)。ルールブックの押下・板の押下・ホームが隠れたときに消える |

**誘導対局の結果の画面の出口。**`CardMatchResult` が誘導対局のときだけ「ログ」「ホームへ」を隠し、板を「最初の関門へ」にする。押すと `CardMatchScreen.gate_pressed` が出て、`Main._on_tutorial_gate_requested()` が対局を捨てて関門の画面へ進む。誘導対局へ入った日(`UiState.first_play_date()`)は `Main._on_title_start_requested()` が初回だけ控える。

**始まりの体力を24から書き換える対局は、書き換えた直後に `CardMatchReset.adopt_hp()` を呼ぶ**(誘導対局・ソロモード・CPU戦の設定。能力の実演と画面の見かたは `CardMatchScreen._adopt_hp()` から。パズルは `CardMatchLog.adopt_hp()` だけ)。情報帯とログは `_begin_state()` の中で一度24を見ており、覚え直させないと差を被弾として出す。

**段階を終えたときの一言には、その場の実際の数値を差し込む。**駒の名前・砂の前後・
相打ちで双方が削れた量を `MatchState` から読んで前置きにする。
**攻撃だけは後から数える**必要がある。`attack_performed` はダメージの解決より前に出るため、
続けて届く `unit_damaged` / `hp_changed` を数えながら文を組み直す。

**誘導対局は専用のモードを作らず、CPU戦の骨組みへ台本を重ねるだけにする。**ルールは `MatchState` /
`MatchAction.apply()` をそのまま通す。専用モードを作ると、対局のルールが2箇所に分かれて食い違う余地が生まれる。

**台本は `TutorialScriptData`(Resource、`resources/tutorial/tutorial_script.tres`)が持つ**(GameDesign.md 18章)。
両者の山札のid(並び=引く順。`MatchState.keep_deck_order` で切らずに始める)、相手の開始HP、
そして**両者の手を順に並べた `steps`**。各手は `side`("a"/"b"/"info")・`kind`(play/attack/flip/
flip_right/end_turn/mulligan)・指示の文・終えたときの説明・光らせる数字を持つ。`auto: true` の手(プレイヤーのターン終了とその後のCPUの手)は手順に数えず、直前の手順へ含める(`TutorialScriptData.funnel_numbers()`)。**盤面のどの枠へ
置くか/どの枠を攻撃するかは枠番号ではなく`ref`(置いた駒に付ける参照名)で持つ**——空き枠は
プレイヤーが自由に選べるため、置き先の枠番号は対局のたびに変わりうる。`CardMatchTutorial._refs`
(参照名→`CardInstance`)がこれを盤面上の実際の枠へその場で引き直す。
台本をコードへ書かないのは、カードの調整で成立しなくなったときに `.tres` だけを直せば済むようにするため。

- **CPUの手は台本から出す**。`TutorialCpuStrategy`(`CardCpuStrategy`を継承するが貪欲法は呼ばず、
  `CardMatchTutorial.cpu_action()`へ委譲するだけ)を`_cpu`に差し、既存の間合い(1手ずつ間を置く)を
  そのまま使う。台本のCPUの手が尽きると(次の手の`side`が"a"になると)`end_turn`を返して自分で
  ターンを終える
- **プレイヤーの操作は、台本の次の手と一致するものだけを通す**。手札・駒の選択と行動の確定、
  それぞれの入口で `CardMatchTutorial.gate_*()`(関門)を呼び、誘導対局の間だけ答えを返す。
  通常の対局(`_active == false`)では常にtrueを返す
- マリガンは札を選べず「このままで開始」だけを受け付ける(`CardMatchMulligan.picking_disabled`)
- **相手の手の実況は出さない**。`CardMatchTurnFeed` が `CardMatchTutorial.visible` を見て黙る(すなえるが先に同じことを言うため)。
  相手の札が開く場所も `CardMatchTutorial.reveal_center()` が左のくぼみの上へずらす
- 成立は `tools/tests/tutorial_script_tests.gd` が確かめる(台本の手を順に `MatchState` へ直接適用し、
  すべて合法で、要所の数値が合っていて、最後の手でプレイヤーが勝つ)

**画面の合格基準は `tools/tests/tutorial_ui_audit.gd` が見る**(台本を最後まで指しながら、言葉が替わるたびに字の大きさ・重なり・見切れ・
相手の駒への掛かりを測る。途中で向きを替えて戻す)。通しで勝てることは `tutorial_flow_smoke.gd` が見る。

**`assets/mascot/mascot_avatar.png` はアカウントのアイコンとゲームの外(Discord・X)で使う絵**。誘導対局とホームは `Sunaeru` が描く。
生成元は `assets/mascot/sources/` に置き `.gdignore` で管理外にする。

**表情の差分は持たない**(口を描かないため。GameDesign.md 18章)。気持ちは跳ねる動きと目の向きで見せる。

**すなえるの言葉は相手の砂丘の右側へ書く**(`TutorialVoice._plan_board()`)。台本で相手が使うのは枠0と1だけで、そこより右には何も立たない。
引き直しの間は見出しの場所で話すため、`_tutorial` を `_mulligan` より後に `add_child()` し、暗幕より手前へ出す。

**段階を終えたときの説明は `Timer` で流さず「つぎへ」を押すまで残す**(GameDesign.md 18章)。
1秒程度で自動的に切り替えると読み切る前に消え、**案内が最初の1回しか出ていないように見える**。
