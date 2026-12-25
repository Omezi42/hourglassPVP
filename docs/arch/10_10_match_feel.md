# 10.10 対局中演出・QOL(GameDesign.md 9章)

対局の緊張感・操作性・状況把握を支援する演出・UI群。コード描画は共通の言語(`UiPalette` / `UiKit`。4.0節)に従う。

| クラス | 責務 |
|---|---|
| `CardMatchAlert`(`scripts/ui/card_match_alert.gd`) | タイムリミット演出(焦燥演出)。残り15秒以下で脈動・警告表示 |
| `CardMatchDamageAssist`(`scripts/ui/card_match_damage_assist.gd`) | 盤面総攻撃力(直接攻撃打点)の算出とアシスト表示。相手の `MatchInfoBand.hp_bar_rect()` の右隣へ `_ready()` で位置を決め、枠を描かない |
| `CardMatchActionHistory`(`scripts/ui/card_match_action_history.gd`) | 直前の手の列。`watch(state)` で `MatchState` の `unit_played` / `spell_cast` / `attack_performed` / `unit_flipped` / `flip_right_used` を受けて積む(自分・CPU・オンラインのどの適用経路でも同じ信号が出るため、経路ごとに積まない)。`_begin_state()` が `_effects.watch()` の隣で呼ぶ。板の上だけでカーソルを受け(`_has_point`)、`CardMatchReader.hover_card()` で詳細を出す。結果パネル・ログより背面へ足す |

- **タイムリミット演出**: `CardMatchClock` の残り時間を監視し、残り15秒を切ると警告パルス(アンバー〜赤)と微細な揺れを付与する。
- **打点アシスト**: 自陣の攻撃可能ユニットが与えるダメージ(`CardDuelEffects.strike_power()`)の合計を控えめに表示。守護に阻まれるかは `MatchState.can_attack_player()` で決め(守護を無視できるときも実際の攻撃と同じ答えになるため)、直接打点には相手プレイヤーを攻撃できない駒を入れない。

---

## 10.10.0 対局画面の見た目(GameDesign.md 9章「対局画面の見た目」)

**見た目は独立した層として持つ。**`MatchState`・各進行役(`CardMatchStrike` 等)・`CardMatchTouch` は
見た目を知らず、座標定数と `_draw()` を持つクラスだけが担う。

| クラス | 責務 |
|---|---|
| `CardMatchStage`(`scripts/ui/card_match_stage.gd`) | 砂丘2面(`SandScene`。奥=相手・手前=自分)と、演出の道具の組 `SandStage` を作って駒と進行役へ配る。手番の側を明るくし、画面が進みを飛ばしたとき(向きの変更・対局の作り直し)は `sweep()` で砂粒と跡を消す |
| `MatchRail`(`scripts/ui/match_rail.gd`) | 砂丘の境に渡した手番の板。2つの砂丘のあいだへ挟み(`SandScene.slip_behind_front()`)、下端は手前の砂丘が埋める |
| `MatchTurnEnd` / `MatchClockMark` / `MatchFlipMark` / `MatchCoinMark` | 板の上の部品。ターン終了 / 持ち時間(時計を持たない対局は「∞」)/ 両者の反転権の粒 / コイン |
| `MatchInfoBand` / `MatchBandPlan` | 片方の情報。座標は `MatchBandPlan` が横と縦で字の大きさごと持ち替える(拡大した字はぼけるため) |
| `MatchHpMark` / `MatchManaMark` | 体力の数字と溝(`SandGroove`)/ マナの数字と菱形の粒 |
| `HandCardPaint`(`scripts/ui/hand_card_paint.gd`) | 札の面の絵(`CardFaceArt`。10.19節)の上へ、名前・キーワード・数字・紋章・レアリティの菱形を描く。印の形は `SandMarks` |
| `UiFonts.display_font_for()`(`scripts/ui/styles/ui_fonts.gd`) | 語の字がすべて見出し用のサブセットにあるときだけ明朝を返し、1字でも無ければ本文用を返す(1語の中で書体が混ざらないため) |

- **子の順がそのまま重なりの順になる。**砂丘と板 → 駒の足元の層 → 砂の跡 → 情報帯 → 駒 → 手札 → 砂粒 → 重ね物(始まりの場面・マリガン・結果・ログ)。
  重ね物は `CardMatchBuild.overlays()` が足す順で決まる
- **揺れ(`CardMatchShake`)を掛けるのは砂丘2面・足元の層・駒だけ。**字と板は読めなくなるため揺らさない
- **相手の列の駒は 0.92 倍にする**(`CardMatchLayout.FOE_ROW_SCALE` を `CardView.base_scale` に掛ける)。数字と名前は手前の列と同じ大きさに保つ。
  `pivot_offset` を駒の中心に置き、`position` / `size` は変えない。これにより `CardFlipBeam.unit_center()` / `CardMatchGeometry.slot_center()` /
  ドラッグの当たり判定は等倍の座標のまま使える(Godot は `scale` を持つ `Control` の入力を正しく変換する)
- **札の面は、いちばん大きく見せるときの大きさで1度だけ焼く**(`CardView.shown_pixels()`。乗せて膨らむ札は `swell` ぶんを足して答える)。
  膨らむ途中の大きさで答えると、焼きの段の境目をまたいだコマで面が抜けるため
- **面・輪・線は `ShapePaint`(`scripts/ui/styles/shape_paint.gd`)を通して三角形の primitive で描く。**引数は
  CanvasItem の同名の `draw_*` に描き先の RID を足しただけ。Godot のポリゴン系の描画は描き直すたびにGLの番号を
  使い捨て、Web版ではそれがメモリとして積み上がるため(Pitfalls.md)。`tools/check.sh` が直接呼び出しを見張る
- **何度も同じ形で描く飾りは `ShapeCache`(`scripts/ui/styles/shape_cache.gd`)を通し、2回目からは三角形の列を控えたメッシュ1枚で描く。**
  控えるのは2回以上描かれた形だけ・数に上限あり(動きの途中の値までメッシュにすると、Web版でGLの番号を使い捨てるため)。キーには形を決める値をすべて入れ、位置は入れない
- 座標は `CardMatchLayout` が持つ(4.7節)。**`CardMatchGeometry` は置かれた部品の位置・縮尺から読むだけ**なので、
  値を変えれば座標系の問い合わせは追従する

## 10.10.1 対局画面の手触り(GameDesign.md 9章「操作への反応」)

**新しい画面要素を足さず、既存の要素へ反応を足す。**実装済み。どこが持つかだけを残す。

| 反応 | 持つ場所 |
|---|---|
| 手札の並び・傾き・育つ・ほどける・首振り・放した札が戻る | `CardMatchHand`(札ごとのばね。10.25節) |
| 出せない札の理由・足りない粒の赤 | `CardMatchGesture.why_not(index)` が文を決め、`HandCard.note` が札の上へ出す / `MatchInfoBand.flash_short(cost)` |
| 立てた器がそのまま落ちる | `CardMatchHand.standing_at(slot)` が札を渡し、`CardPlaceFx` が浮いた高さから落とす |
| 粒の光と吸い込み | `MatchInfoBand.highlight_cost(n)` / `spend_toward(n, target)`。呼ぶのは `CardMatchHand`(読んでいる・持っている札のコスト)と `CardMatchEffects`(`unit_played` / `spell_cast`) |
| バッジの跳ね | `CardView` が `unit` の前回値を控えて差分で `stat_punch` を1.0にし Tween で戻す。描画は `1 + stat_punch * 0.3` の拡縮 |
| 身構え | `CardMatchTargets` が光っている相手の駒へカーソルが乗ったら `CardView.brace = true` |
| 取り消しの「戻る」 | `CardMatchSelection.clear()` を受けた画面側が `CardView.play_unselect()`(0.1秒で縮めて消す) |
| 取り消しで予測の丸・「反転」ボタンを畳む | `CardViewPreviewFade`(`CardView.preview_health` のセッターが 0以上→-1 を見て、最後に描いた値を残して係数 1→0・倍率 1→`UNSELECT_SHRINK` を `UNSELECT_DURATION` で動かす。描くのは `CardViewPaint.preview()`)/ `ButtonFold`(`_refresh_buttons()` が `_flip_button` へ `set_shown()`。消すときは `modulate:a` を落としてから非表示にし、畳んでいる間は `mouse_filter` を無視) |
| 選択の輪が締まって出る | `CardViewRing`(`selected` の false→true をフレーム末に1度だけ見て `play_select()`。`CardView.select_amount` を 0→1、`CardViewPaint.pedestal_ring()` が `SELECT_RING_START_SCALE` / `SELECT_RING_START_ALPHA` から補間。取り消しの `play_unselect()` と守護の明滅 `blink_guard()` も同じ補助が持つ) |
| HP帯を狙う返事 | `MatchInfoBand.aimed`(`CardMatchPointer.set_hover_target()` が `FACE` のとき立てる。ホバーもドラッグも同じ経路)が体力の溝 `SandGroove.aimed` へ渡り、脈の速さ(`CardView.BRACE_PULSE_SPEED`)を変える。矢印の先端は `hp_badge_global_center()` へ吸着(`CardMatchGesture`) |
| マリガン中の手札の扇・結果のボタンの出 | `CardMatchMulligan.fan_requested` を `CardMatchHand.fade()` が受ける(扇の `modulate.a` を `OVERLAY_DIM_FADE` で動かす)/ `CardMatchResult._set_buttons_shown()` が `_process` の行の出と同じ時計で、最後の行の後に `BUTTON_FADE` で出す |
| 守護で狙えない駒の「だめ」 | `CardMatchTouch._refuse_target()` が `RefuseShake.play_in_place(view)`(`RefuseShake.SWINGS` / `STEP`)と、守護の駒の `CardView.blink_guard()` を呼ぶ。音は無い |
| 札がほどけて器になる / 相手の札を見せる | `CardPlaceFx`(`scripts/ui/card_place_fx.gd`。画面の子のオーバーレイ)。`CardMatchEffects._on_unit_played()` が `play(view, card, from, reveal, face_scale, center, land)` を呼ぶ。手元で出した札は `queue_drop_origin()` の控えから、控えが無い手(相手・リプレイ・観戦)は手札の山から卓の中央で開いてから台座へ。1枚ずつ順に見せ、見せている間は `CardMatchEffects.placing()` が真で `CardMatchEffectStrike._queue()` が紋章を持ち越し、`finished` で `flush()` する。盤面の描き直しは設置効果の演出が終わるまで待たされるため、出た駒だけ `show_unit()` で先に映す |
| 着地の重さ | `CardUnitFx.weight_for_cost(cost)` → `play_land(weight, time_rate, wait)`(軽い=低く短く / 通常 / 重い)。`wait` は空から落ちた物が先に当たる登場で、器が立ち始めるまでの秒(`SandMove.stand_at()`)。重いものの揺れは `CardMatchEffects._land()`。固有の登場は `heavy_land()` を優先 |
| 発動の溜め | `UnitWindupFx.play(view, time_rate, with_shadow)`(器が砂へ沈んで膨らみ、砂の影が起き上がる。終わる秒を返し、自分で消える)。紋章は `CardMatchEffectStrike._after_windup()`、カードの演出は `_start_signature()` が溜めの後に始める(溜めの間は `_winding` で次の演出を並べる)。`SandMove` は砂がそのまま像になるため影を出さない |
| 狙いの線 | `CardDragArrow`(`arc_path()` が二次ベジェの点列と矢尻の向きを、`draw_arrow()` が板の色で縁取った砂色の線を描く。攻撃・設置効果・砂術のどれも同じ1本) |
| ホバー音 | `SoundBank.Sfx.HOVER`。`wire_buttons()` が `mouse_entered` にもつなぎ(無効のボタンを除く)、対局中の駒・手札・吸い付いた枠は `CardMatchGesture` が鳴らす(カーソルの出来事であり盤面の状態ではないため `CardMatchSound` を経由しない) |

## 10.10.3 決着の瞬間・HPが少ないとき・毒砂(GameDesign.md 9章「演出」)

| 仕組み | 持つ場所 |
|---|---|
| 終局の受け口 | `CardMatchFinale.on_match_ended()`。`MatchState.match_ended` は手の適用中に出るため、ここでは後始末(`CardMatchOutcome.finish()`)だけを即座に済ませ、見せる側は `_pending` に積む。`CardMatchScreen.on_strike_finished()` と、演出の無い経路のための `call_deferred` の両方から `_try_start()` を呼び、**攻撃・紋章の演出が終わっていればそこで始める**(1度だけ) |
| 決着の一撃の時間の流れ | `CardMatchFinale.on_impact()`。`CardMatchStrike` / `CardMatchEffectStrike` の当たった瞬間から呼び、終局していてHP0の側があれば `Engine.time_scale` を下げ、`ignore_time_scale` のタイマーで戻す。`CardMatchReset` と画面を離れる経路でも1.0へ戻す |
| 溝の割れ・ひび・鼓動 | `SandGroove`(体力の溝)。ひびの本数はHPから毎回決め(`cracks`)、割れは `play_break()` の進捗だけを持つ。割れた後は空の溝とひびを残し、`MatchInfoBand.reset()` で消す |
| 「決着可能」の光 | `CardMatchDamageAssist.sync()` が前回の判定を控え、偽→真に変わった瞬間だけ光らせる |
| 毒砂 | `MatchState.unit_poisoned(side, slot)` を毒砂が体力を0にした瞬間に出す。`CardMatchEffects` が枠を控え、続く `unit_destroyed` で `play_break()` の代わりに `CardView.play_melt()` を呼ぶ |
| 「つぎはここ」(GameDesign.md 18章) | `NextMark`(入口の子。縁と札は1度だけ描き、脈は濃さだけを動かす)。どの入口に付けるかは `NextStep.current()` が戦績の対局数・関門に挑んだことがあるか(`SoloProgress`)・今日の1問を解いたか(`PuzzleProgress`)から決め、読み直すたびに掛け直す |

## 10.10.4 始まりの場面とカードの演出(GameDesign.md 9章「演出」「カードの演出」)

**始まりの場面(`CardMatchOpening`)**は自分の `SandScene` を持ち、器2つ → 名札 → 砂丘と板がせり上がって盤面へ重なる、の順に見せる。
砂の面を描き終えるまで(`SandScene.painted()`)は動きを止め、幕(`_cover`)で隠しておく。待機画面から続くときの幕は、そこで描いてある地形と器そのもの
(`SandView`)で、描き終えたら空と器を先に外し、手前の砂だけを薄れさせる(同じ絵を重ねたまま薄れさせると、器が透けるため)。
オンライン対戦は `wait()` で自分の器だけ(ルームマッチの部屋から続くときは両方)を立て、相手のデッキが届いたら `enter()` が続きから始める。待つあいだに向きが変わったら `turn()` で組み直す。`open_match(then)` の `then` はマリガン(無い対局ではCPUの1手目)を始める。
誘導対局は挟まない。砂粒の層は手前の砂と一緒に動かす(置き去りにすると粒が横一列に残るため)。

**カードの演出に出てくる物は、すべて砂粒の像で見せる**(`SandMove`)。

| クラス | 責務 |
|---|---|
| `SandShape`(`scripts/ui/sand/sand_shape.gd`) | 像の粒の並び。カードごとのモチーフの白い絵(`assets/hourglasses/emblems/{id}.png`)を升目で拾い、縁・日の当たる所・陰・囲まれた内側に分けて控える。紋章(器の影)は使わない——鐘や槌そのものの形が要るため |
| `SandForms`(`scripts/ui/signature/sand_forms.gd`) | モチーフの絵そのままではない像。`trimmed()` 飾りの星や線を外したモチーフ、`lattice()` 線だけのモチーフ(後ろの駒を透かす檻など)、`half()`・`part()` モチーフの一部分、`disc()`・`hoop()`・`bar()`・`thorn()`・`coin()`・`slab()` 基本の形、`slip()` 引いた札の形、`vessel()` 器そのものの形。控えの `static var` は `SandMove` や各カードの演出に置かず、ここへ集める(終了時に落ちるため。Pitfalls.md) |
| `SandFigure`(`scripts/ui/sand/sand_figure.gd`) | 像1体。`gather`(集まる)と `loose`(崩れる)を変えるだけで、粒の計算は頂点シェーダー(`figure.gdshader`)が持つ。1体で1回の描画 |
| `SandWhirl`(`scripts/ui/sand/sand_whirl.gd`) | 渦を巻く砂の柱(`whirl.gdshader`) |
| `SandMove`(`scripts/ui/signature/sand_move.gd`) | 1枚ぶんの演出の土台。`figure()`・`spray()`・`ring()` と、型ごとに全カード共通の結果の印(`strike()` 弾けて波紋 / `bless()` 明るい砂と波紋)。`deck()` はその側の山札の字の位置。頭上に出す像は `overhead()` に置く(奥の列は卓の上端に当たって下がるので、器を隠さないよう右へよける) |
| `SandBrush`(`scripts/ui/signature/sand_brush.gd`) | 砂の出し方。時刻は通常の尺の秒、長さは駒の拡大を掛ける前の px。`puff()` 一度に散る / `jet()` 噴き出す / `flow()` 点から点へ流れる / `trace()`・`line()` 道に沿って残る / `tail()` 動く像が引く尾。道は `span()`・`jagged()`・`round_path()`・`spiral()`。色は `body()`(カードの砂)・`hues()`・`fire()`・`water()`・`dust()`。払拭の像は型の色のままだと暗くて形が読めないので、`body()` と `hues()` だけくすみを弱める(粒と波紋は型の色のまま) |
| `SandPlay`(`scripts/ui/signature/sand_play.gd`) | カードの演出の書き方。**カードごとの演出はこれを継ぐ**。`hit`(着弾)と `total`(全体の尺)を決め、`open()` に像の動きと砂を時刻付きで並べ、`land(index)` が型ごとの結果の印を出す。置き場所は `near()`(出どころ)・`over()`(対象)・`base()`(対象の足元)、順に届く演出は `arrive_in_turn()`・`arrive_as()` |
| `SandActor`(`scripts/ui/signature/sand_actor.gd`) | 像1体の動きの並び。`form()` 集まる → `fly()`・`turn()`・`size()`・`shake()` など → `crumble()` 崩れる、をつないで書く。`at()` で時刻を決め、`meanwhile()` で前の動きと重ねる |

- 砂粒(`SandGrains`)は出した後に自分の時計で動く。`SandMove.spray()` を通して速さ・重さ・寿命を短縮版の割合(`pace`)へ合わせる
- 色はカードの砂の色から作り、型の色(払拭・手札戻し・恵与)へ `EmblemStrikeFx.tint()` で寄せる
- `owner` は効果を起こした側で、呼ぶ側(`CardMatchEffectStrike`・`CardMatchEffects`)が詰める。`deck()`・`hand()` の既定はその側、相手の側は `deck(foe())`。`from` は余砂(壊れたとき)でも駒の中心
- `forms()` に並べた形は対局の始めに作っておく(`prepare()`)。像に使うときは `actor()` へ `shape` で渡す(渡さなければモチーフ全体になる)
- 奥の列は相手の体力の溝に近いので、駒の頭上に出す像は溝と数字を隠さない高さへ下げる。置き方は次の3つ
  - 対象の駒の頭上: `crest(index, lift)`。溝に重ならないところまで下げ、下げたぶん右へよける(相手の駒だけを狙う演出は `over(0, 50)` ほどまでなら `over()` でよい)
  - 出どころの駒の頭上: `up` に、出どころから像の最上端までの高さを書く(書かないと奥の列でも下がらない)。像は `near()` に置く
  - 登場: `up` に、いちばん高い像のまん中の、足元からの高さを書く。`near()` が頭より上の像を奥の列で詰める
- 体力の溝を狙う像は、溝から卓の側(`ahead()` の向き)へ離して置く。上へ離すと、相手の溝では画面の外へ出る

**判定の道具 `tools/fx_review/`**: 固有演出を動画に録り、ブラウザで見比べて採否を記録する(ゲームには入らない)。

| ファイル | 役目 |
|---|---|
| `shoot.py` | `python tools/fx_review/shoot.py [演出...] --takes own,foe,again,own_portrait,foe_portrait` で録る。演出のスクリプトか専用の音が前の録画から変わったものだけを録り直す(音を直したら、先に `--import` を通す)。部品(`SandBrush` など)だけを直したときは `--force` を付ける |
| `record.gd` / `record.tscn` | 対局画面で効果を1つずつ起こす役。盤面と手は能力の実演の台本(`CardEffectPlan.stage()`)をそのまま使う(きっかけの作り方を2か所に持たないため)。縦画面は 720x1280 の枠で動かして倒して録り、`shoot.py` が切り出すときに戻す(録画はいつも 1280x720 で書き出されるため) |
| `server.py` / `index.html` | `python tools/fx_review/server.py` で `http://127.0.0.1:8791/` に判定画面を出す。上の「動き / 音」で、演出の動きと、専用の音(持つ演出だけが並ぶ)を別々に判定する |
| `verdicts.json` | 判定の記録(git に入れる)。専用の音の判定は、各演出の `sound` に持つ。動画の `out/` は入れない |

## 10.10.2 メニュー画面群の手触り(GameDesign.md 9章「操作への反応」)

同じ方針。実装済み。

| 反応 | 持つ場所 |
|---|---|
| 画面遷移の横移動 | `ScreenTransitionFx`(`Main._show_only()` の中)。`_show_only()` は進む/戻るを知らないため、`back_pressed` 経由の遷移だけを `going_back = true` で逆方向にし、それ以外は「進む」で揃える |
| Esc / 右クリックで戻る | `Main._unhandled_input()`。現在の画面が `back_pressed` を持てば発行。対局画面は自前で使うため対象外 |
| Escでモーダルを閉じる | `EscClose.attach(host, close)`(`scripts/ui/esc_close.gd`)をモーダルの `_ready()` で付ける。`host` が見えている間だけ `_unhandled_input` でEscを受けて使い切る。手前のノードほど先に受けるため、重なったモーダルは手前から閉じ、下の画面の「戻る」や選択の取り消しへは届かない。付けないもの: 選ぶまで閉じられない札(`CardChallengeResult`・`WaitingCpuPrompt`)。`ConfirmModal` はキャンセルを持つときだけ、`CardDeckFilter`・`CardDeckPeek` は自前で受ける |
| ボタンの押し込みを深く | `CodedButtonStyle` の `State.PRESSED`(ハイライトの明度をもう一段落とし影を1px増やす。全ボタン共通の定数1つ) |
| 絵が矩形から矩形へ飛ぶ(一覧⇄棚 / 品⇄砂金チップ / ミッション受取) | `CardFlightFx.play(texture_or_control, from_rect, to_rect, duration)` の1メソッド。画面ごとに専用クラスを作らない。**演出の完了を待たずに配列操作は即座に行い、見た目だけが追いかける** |
| ホームのタブの横滑り | `_select_tab()` のフェードへ、タブの並び順で符号を決めた横移動を足す |
| 砂の画面の入口に触れる・押す / 状態の光り | `SandTap`(乗る・押すの進み 0〜1 を持つ土台。板・小物・字だけの入口・今日の砂時計が継ぐ)/ `HomeProp.show_note()` が前と違う文になったときだけ光らせる |
| 砂金チップの着地 | `HomeScreen._fly_reward()` が `CardFlightFx` で飛ばしてから `SandMoney.bump()` |
| デッキ編集の出し入れ | `VesselFlight.fly()` が器を弧で飛ばし、着いたら `DeckBed.land()`。運ぶ動きは `DeckCarry`。入らない札は `CardTile.refuse()`(首振りは `RefuseShake` と同じ値)と `DeckPlank.punch()` |
| デッキ編集の枚数の跳ね / 30枚の光り | `CardTile.punch()`・`DeckPiece.set_count()` / `DeckPlank.show_count()` が30に達した回だけ `SandGroove.flash` |
| 図鑑の選び替え / ホバー傾き / 並び替えのスライド | `AlmanacGlass.leave()` → `VesselFlight.fly_shape()` → `arrive()` / `AlmanacGlass` の `felt` / `AlmanacPiece.glide()` |
| ショップ・アカウント | 購入は残高の砂金が品へ流れ(`SandGrains.stream`)、届くと見本が跳ねる(`ShopExhibit.hop()`)/ アカウントは選ぶと見本が跳ね(`AccountSample.hop()`)、日の中のアイコンが砂粒から組み直る(`AccountFace`) |
| みんなのデッキ | 尾根が奥から順にせり上がり、着いたところへ器が左から立つ(`IntroRidge.enter()`)/ 「デッキに追加」は先頭の器が `VesselFlight.fly()` でくぼみへ飛び、着いたら `DeckSlot` に替わる |
