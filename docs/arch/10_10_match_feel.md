# 10.10 対局中演出・QOL(GameDesign.md 9章)

対局の緊張感・操作性・状況把握を支援する演出・UI群。コード描画は共通の言語(`UiPalette` / `UiKit`。4.0節)に従う。

| クラス | 責務 |
|---|---|
| `CardMatchAlert`(`scripts/ui/card_match_alert.gd`) | タイムリミット演出(焦燥演出)。残り15秒以下で脈動・警告表示 |
| `CardMatchDamageAssist`(`scripts/ui/card_match_damage_assist.gd`) | 盤面総攻撃力(直接攻撃打点)の算出とアシスト表示。相手の `PlayerInfoBar.hp_bar_rect()` の右隣へ `_ready()` で位置を決め、枠を描かない |
| `CardMatchActionHistory`(`scripts/ui/card_match_action_history.gd`) | 直前の手の列。`watch(state)` で `MatchState` の `unit_played` / `spell_cast` / `attack_performed` / `unit_flipped` / `flip_right_used` を受けて積む(自分・CPU・オンラインのどの適用経路でも同じ信号が出るため、経路ごとに積まない)。`_begin_state()` が `_effects.watch()` の隣で呼ぶ。板の上だけでカーソルを受け(`_has_point`)、`CardMatchDetail.hover_card()` で詳細を出す。結果パネル・ログより背面へ足す |
| `BoardTable`(`scripts/ui/board_table.gd`) | 卓上装飾のインタラクティブトイ(クリック時の歯車・砂埃アニメーション) |

- **タイムリミット演出**: `CardMatchClock` の残り時間を監視し、残り15秒を切ると警告パルス(アンバー〜赤)と微細な揺れを付与する。
- **打点アシスト**: 自陣の攻撃可能ユニットの攻撃力合計、および相手の守護を考慮した直接打点を算出して控えめに表示。

---

## 10.10.0 対局画面の見た目(GameDesign.md 9章「対局画面の見た目」)

**見た目は独立した層として持つ。**`MatchState`・各進行役(`CardMatchStrike` 等)・`CardMatchTouch` は
見た目を知らず、座標定数と `_draw()` を持つクラスだけが担う。

| クラス | 責務 |
|---|---|
| `MatchBackdrop`(`scripts/ui/match_backdrop.gd`) | 対局画面専用の下地。夜の藍の広間(`RoomPaint` の部品を藍へ寄せて薄く)/ 吊りランプ(子の `SwingingLamp`。鎖の上端を支点に `rotation` だけで揺らす減衰振り子。上の情報帯がイベントを取るため、触れた判定は毎フレームのポインタ位置で行う)/ 卓の中心の光だまり(放射グラデーションの `GradientTexture2D` を1枚。同心の楕円を重ねると段が見える)/ 卓・情報帯・手札・行動の列への落ち影 / 四辺のビネット。`ScreenBackdrop.PLAIN` の代わりに `_build()` の先頭で足す |
| `ActionColumnLayout`(`scripts/ui/action_column_layout.gd`) | 行動の列の縦の並び(3つの群の中心y・区切り線のy)。間隔は `GAP_TIGHT` / `GAP_GROUP` の2つから積み上げて求める。横長のボタンの大きさは `PILL_SIZE`、投了は `SURRENDER_Y` で列の下端へ寄せる。ボタンは `CardMatchBuild.action_column()`、反転権は `CardMatchFlipRight`、エモートは `CardMatchEmote`、時計は `make_clock_dial()` がこれを読んで置く |
| `ActionColumnPanel`(`scripts/ui/action_column_panel.gd`) | 右端の行動の列の地。卓の脇に立てた**1枚の硝子の面**(`UiKit.glass()` + 群の区切りの罫線)。ボタンより先に `add_child()` して背面へ置く |
| `RoundActionButton`(`scripts/ui/round_action_button.gd`, `extends Button`) | 行動の列のボタン。形は2つ:丸い計器(ターン終了 = 真鍮の面、反転権 = 硝子の計器)と、`width` を入れた横長の硝子のボタン(ログ・エモート・投了)。`danger` で赤い縁。**`CodedButton` / `CodedButtonStyle` は使わない**——文字の幅で矩形が伸びる仕組みのため、丸のつもりが楕円のピルになる。`text` は空にして `label` を自前で描き、`_get_minimum_size()` を直径(または `width`)で固定する。`filled`(ターン終了の金真鍮の面)/ `badge`(反転権の残り回数・エモートの残り秒)/ `ring_ratio` + `sub_label`(縁の砂の輪と残り時間)を持つ。乗る・押すは `Button` の状態を見て自前のトゥイーンで動かし(`UiPalette.DUR_HOVER` / `DUR_PRESS`)、`disabled` は `Button` のものをそのまま使う |
| `TurnClockDial`(`scripts/ui/turn_clock_dial.gd`) | 行動の列の持ち時間の計器(GameDesign.md 9章)。いま手番の側の残り時間を縁の砂の輪と中の数字で1つだけ出し、時計を持たない対局は「∞」。`mirror` に縦のターン終了ボタンを渡すと計器を隠し、輪と数字(`ring_ratio` / `sub_label`)をそちらの縁へ映す。輪の描画は static の `draw_ring()`。書き込むのは `CardMatchClock.refresh_bars()` / `clear()` だけで、`CardMatchScreen._clock_dial` を直に触る(画面側の公開メソッドを増やさないため)。位置は `TurnClockDial.COLUMN_CENTER_Y` を `CardMatchBuild.make_clock_dial()` が読む |
| `FlipRightGauge`(`scripts/ui/flip_right_gauge.gd`) | 反転権ボタンの下の札。自分と相手の残り回数を総回数ぶんの粒で並べる(GameDesign.md 9章)。`CardMatchFlipRight` が持ち、`refresh()` のたびに `state.flip_right_remaining` と `first_side` から総回数を引いて渡す。再生・観戦でも出す(見る側にも両者の残りが分かる) |
| `HandCardPaint`(`scripts/ui/hand_card_paint.gd`) | 札の面の絵(`CardFaceArt`。10.19節)の上へ、名前・キーワード・数字・紋章・レアリティの菱形を描く。印の形は `SandMarks` |
| `UiFonts.display_font_for()`(`scripts/ui/styles/ui_fonts.gd`) | 語の字がすべて見出し用のサブセットにあるときだけ明朝を返し、1字でも無ければ本文用を返す(1語の中で書体が混ざらないため) |

- **卓の奥行きは `BoardTable` が額と面を台形で描く**ことで出す(`PERSPECTIVE_INSET`:奥の辺を
  左右それぞれ何px狭めるか)。**額は `FRAME_WIDTH` の細い暗い縁 + 真鍮の線で、最前面の層(`_rail_layer`)にリング状のポリゴンとして描く**。
  マットの層は `_place_mat()` が額の外側の斜辺に合わせて置く(細い額では内側の矩形いっぱいに敷くと隅が額の外へはみ出すため)。マットの縁飾りが額の斜辺と平行になるよう、`PlaymatPaint.draw_mat()` は
  `top_inset` / `bottom_inset` を受け取って台形として描く(相手側 = 全量と半量、自分側 = 半量と0)。
  ショップ・アカウントの見本は引数を省略して矩形のまま
- **縦画面ではログ・エモート・投了の元のボタンを画面の外(`CardMatchLayout.OFFSCREEN`)へ置く**(縦のメニューから開くため)。ターン終了ボタンが持ち時間の輪を映す
- **相手の列の駒は 0.92 倍にする**(`CardMatchLayout.FOE_ROW_SCALE` を `CardView.base_scale` に掛ける)。
  `pivot_offset` を駒の中心に置き、`position` / `size` は変えない。これにより
  `CardFlipBeam.unit_center()` / `CardMatchGeometry.slot_center()` / ドラッグの当たり判定は
  等倍の座標のまま使える(Godot は `scale` を持つ `Control` の入力を正しく変換する)。
  攻撃の演出(`CardViewStrike`)は描画側の変換で駒を動かしており、`scale` と干渉しない
- **台座は `CardViewPaint.pedestal_base()` が「上面の楕円 + 側面の帯」の器として描く**。
  側面は上面の楕円の下半分を `PEDESTAL_HEIGHT` ぶん下へ押し出した帯で、暗い真鍮の縦グラデーション。
  輪(`pedestal_ring()`)は上面の縁に掛ける。接地の影は器の足元へ移す
- **情報帯(`PlayerInfoBar`)は板を持たず、器具を並べる**(GameDesign.md 9章「情報帯」)。
  名札は板を持たず字だけ。肖像のメダルの真鍮の輪は `_brass_ring()`(外周と内周を1つのポリゴンにして縦グラデーション)、
  数値の宝石は `UiKit.gem()`(`_badge()`)、山・墓地・手札の札は `UiKit.well()` に「見出し 数字」の横1行で描く。**右の群(マナ・山の札)は帯の右端から `RIGHT_GROUP_WIDTH` の位置を原点に置く**(`_right_x()`)ため、帯の幅が違う画面(ルール画面の図)でも右端に揃う。帯の最小幅は `MIN_WIDTH`。持ち時間は情報帯には持たず、
  行動の列の `TurnClockDial` が出す。要素の並び・シグナルの受け口は変えない
- **情報帯の本体は値が変わったときだけ描き直す。**絶えず動く光(HPの砂粒のきらめき・手番の輪・的の赤い縁・
  支払うピップの脈打ち)は子の `PlayerInfoBarFx` が持つ。本体は影・板・真鍮の輪を重ねる重い絵で、
  毎フレーム描き直すと対局中の処理時間の4割を占めたため。`PlayerInfoBarFx` と卓の砂埃(`BoardDust`)は光の形を
  `PaintedShape`(`scripts/ui/painted_shape.gd`)に1度だけ描き、毎フレームは位置・拡大・不透明度だけを動かす
  (描き直しの手間を減らすため)。情報帯の本体は、被弾で動くHPの器の中身(`_hp_layer`)・増減の数字(`_float_layer`)・
  支払いの粒・山札の脈打ちを別の層へ分け、本体は値が変わったときだけ描き直す。`CardView` も1手ごとの配り直しで
  見た目を決める値(`_look()`)が変わったときだけ描き直す
- **面・輪・線は `ShapePaint`(`scripts/ui/styles/shape_paint.gd`)を通して三角形の primitive で描く。**引数は
  CanvasItem の同名の `draw_*` に描き先の RID を足しただけ。Godot のポリゴン系の描画は描き直すたびにGLの番号を
  使い捨て、Web版ではそれがメモリとして積み上がるため(Pitfalls.md)。`tools/check.sh` が直接呼び出しを見張る本体の公開プロパティ(`active` / `targetable` /
  `display_name` など)は代入で描き直すセッターを持ち、本体の `_draw()` の最後に `_sync_fx()` で層へ値を渡す
- **何度も同じ形で描く飾り(宝石・紋章の印・コストの菱形・硝子と真鍮の面・メダル)は `ShapeCache`(`scripts/ui/styles/shape_cache.gd`)を通し、2回目からは三角形の列を控えたメッシュ1枚で描く。**宝石1つでも primitive は100を超え、GDScriptから1つずつ渡すとカードを並べる画面の描き直しに数百msかかったため。控えるのは2回以上描かれた形だけ・数に上限あり(動きの途中の値までメッシュにすると、Web版でGLの番号を使い捨てるため)。キーには形を決める値をすべて入れ、位置は入れない
- **楕円の分割数は半径から決める**(`UiKit.ellipse()`。`ShapePaint.circle()` と同じ割合、上限48)。縦のグラデーションの横幅は、高さの昇順に左右の鎖を1度ずつ歩いて求める(辺を毎回すべて調べると頂点数の2乗かかる)
- 座標は `CardMatchLayout` が持つ(4.7節)。**`CardMatchGeometry` は置かれた部品の位置・縮尺から読むだけ**なので、
  値を変えれば座標系の問い合わせは追従する

## 10.10.1 対局画面の手触り(GameDesign.md 9章「操作への反応」)

**新しい画面要素を足さず、既存の要素へ反応を足す。**実装済み。どこが持つかだけを残す。

| 反応 | 持つ場所 |
|---|---|
| 手札の並び(隣が避ける / ドローで場所を空ける / 相手手番で沈む / 掴んだ札を薄くする / 放した札が弾んで戻る) | `CardMatchHandLayout`(位置は代入せず Tween。同じ行き先へ向かう Tween は掛け直さない。沈める量は `SUMMONED_SINK` と同じ語彙) |
| ホバー中の札の傾きと光の筋 | `HandHoverSheen`(ホバー中の札の子に付け替える1個のノード。札の `rotation` へ傾きを足し、光の筋は `clip_contents` の中で `TextureRect` を動かすだけで札を描き直さない) |
| 掴んだ札の膨らみと影 | `CardDragPreview` |
| 出せない札の首振り・足りないピップの赤 | `CardMatchHandLayout.refuse(view)` / `PlayerInfoBarFx.flash_short(cost)`。呼ぶのは `CardMatchTouch.on_hand_pressed()` |
| ドラッグ中の傾き | `CardDragPreview`(移動の速度から傾きを決める。`CardView._get_drag_data()` はこれを作って返すだけ) |
| 放した位置から台座へ滑る | `CardMatchTouch.on_slot_drop()` が放した座標を控え、`unit_played` を受ける既存の経路で滑らせてから `play_land()` |
| ピップの光と吸い込み | `PlayerInfoBar.highlight_cost(n)` / `spend_toward(n, target)`。呼ぶのは `CardMatchPointer.on_view_hovered()` / `on_view_left()` と `CardMatchEffects`(`unit_played` / `spell_cast`) |
| バッジの跳ね | `CardView` が `unit` の前回値を控えて差分で `stat_punch` を1.0にし Tween で戻す。描画は `1 + stat_punch * 0.3` の拡縮 |
| 身構え | `CardMatchTargets` が光っている相手の駒へカーソルが乗ったら `CardView.brace = true` |
| 取り消しの「戻る」 | `CardMatchSelection.clear()` を受けた画面側が `CardView.play_unselect()`(0.1秒で縮めて消す) |
| 取り消しで予測の丸・「反転」ボタンを畳む | `CardViewPreviewFade`(`CardView.preview_health` のセッターが 0以上→-1 を見て、最後に描いた値を残して係数 1→0・倍率 1→`UNSELECT_SHRINK` を `UNSELECT_DURATION` で動かす。描くのは `CardViewPaint.preview()`)/ `ButtonFold`(`_refresh_buttons()` が `_flip_button` へ `set_shown()`。消すときは `modulate:a` を落としてから非表示にし、畳んでいる間は `mouse_filter` を無視) |
| 選択の輪が締まって出る | `CardViewRing`(`selected` の false→true をフレーム末に1度だけ見て `play_select()`。`CardView.select_amount` を 0→1、`CardViewPaint.pedestal_ring()` が `SELECT_RING_START_SCALE` / `SELECT_RING_START_ALPHA` から補間。取り消しの `play_unselect()` と守護の明滅 `blink_guard()` も同じ補助が持つ) |
| HP帯を狙う返事 | `PlayerInfoBar.aimed`(`CardMatchPointer.set_hover_target()` が `FACE` のとき立てる。ホバーもドラッグも同じ経路)が `PlayerInfoBarFx.aimed` へ渡り、縁の太さ(`RIM_AIM_WIDTH`)と脈の速さ(`CardView.BRACE_PULSE_SPEED`)を変える。矢印の先端は `PlayerInfoBar.hp_badge_global_center()`(右端のHPの器の中心)へ吸着(`CardMatchTouch._aim_at()`) |
| マリガン中の手札の扇・結果のボタンの出 | `CardMatchMulligan.fan_requested` を `CardMatchHandLayout.fade_fan()` が受ける(扇の `modulate.a` を `OVERLAY_DIM_FADE` で動かす)/ `CardMatchResult._set_buttons_shown()` が `_process` の行の出と同じ時計で、最後の行の後に `BUTTON_FADE` で出す |
| 守護で狙えない駒の「だめ」 | `CardMatchTouch._refuse_target()` が `RefuseShake.play_in_place(view)`(手札の `refuse()` と同じ `RefuseShake.SWINGS` / `STEP`)と、守護の駒の `CardView.blink_guard()` を呼ぶ。音は無い |
| 札がほどけて器になる / 相手の札を見せる | `CardPlaceFx`(`scripts/ui/card_place_fx.gd`。画面の子のオーバーレイ)。`CardMatchEffects._on_unit_played()` が `play(view, card, from, reveal, face_scale, center, land)` を呼ぶ。手元で出した札は `queue_drop_origin()` の控えから、控えが無い手(相手・リプレイ・観戦)は手札の山から卓の中央で開いてから台座へ。1枚ずつ順に見せ、見せている間は `CardMatchEffects.placing()` が真で `CardMatchEffectStrike._queue()` が紋章を持ち越し、`finished` で `flush()` する。盤面の描き直しは設置効果の演出が終わるまで待たされるため、出た駒だけ `show_unit()` で先に映す |
| 着地の重さ | `CardUnitFx.weight_for_cost(cost)` → `play_land_weighted(weight, time_rate)`(軽い=低く短く / 通常 / 重い)。重いものの揺れは `CardMatchEffects._land()`。固有の登場は `heavy_land()` を優先 |
| 発動の溜め | `UnitWindupFx.play(view, time_rate)`(駒の子に止め絵を砂の色で重ね、焼いた枠の層を加算で光らせ、輪を縮める。終わる秒を返し、自分で消える)。紋章は `CardMatchEffectStrike._after_windup()`、カードの演出は `_start_signature()` が溜めの後に始める(溜めの間は `_winding` で次の演出を並べる) |
| 攻撃ドラッグの矢印 | `CardDragArrow`(`arc_path()` が二次ベジェの点列と矢尻の向きを返す。`CardSpellAim` も同じ関数で弧にする) |
| ホバー音 | `SoundBank.Sfx.HOVER`(ホバー専用の `hover.wav`。詳細は9章)。`wire_buttons()` が `mouse_entered` にもつなぎ(無効のボタンを除く)、対局中の駒・手札は `CardView` が直接鳴らす(カーソルの出来事であり盤面の状態ではないため `CardMatchSound` を経由しない) |

## 10.10.3 決着の瞬間・HPが少ないとき・毒砂(GameDesign.md 9章「演出」)

| 仕組み | 持つ場所 |
|---|---|
| 終局の受け口 | `CardMatchFinale.on_match_ended()`。`MatchState.match_ended` は手の適用中に出るため、ここでは後始末(`CardMatchOutcome.finish()`)だけを即座に済ませ、見せる側は `_pending` に積む。`CardMatchScreen.on_strike_finished()` と、演出の無い経路のための `call_deferred` の両方から `_try_start()` を呼び、**攻撃・紋章の演出が終わっていればそこで始める**(1度だけ) |
| 決着の一撃の時間の流れ | `CardMatchFinale.on_impact()`。`CardMatchStrike` / `CardMatchEffectStrike` の当たった瞬間から呼び、終局していてHP0の側があれば `Engine.time_scale` を下げ、`ignore_time_scale` のタイマーで戻す。`CardMatchReset` と画面を離れる経路でも1.0へ戻す |
| 器の砕け・ひび・鼓動 | `HpVesselFx`(`PlayerInfoBar` の子のオーバーレイ)。ひびの本数はHPから毎回決め(状態を持たない)、砕けは `play_shatter()` の進捗だけを持つ。砕けた後は空の器とひびを残し、`PlayerInfoBar.reset()` で消す |
| 「決着可能」の光 | `CardMatchDamageAssist.sync()` が前回の判定を控え、偽→真に変わった瞬間だけ光らせる |
| 毒砂 | `MatchState.unit_poisoned(side, slot)` を毒砂が体力を0にした瞬間に出す。`CardMatchEffects` が枠を控え、続く `unit_destroyed` で `play_break()` の代わりに `CardView.play_melt()` を呼ぶ |
| 「つぎはここ」(GameDesign.md 18章) | `NextStepMark`(札の最後の子のオーバーレイ。段位の表示に隠れないよう札の描画に入れない)。どの札へ掛けるかは `BattleTab._next_step_tile()` が戦績の対局数・遠征を始めたことがあるか(`SoloProgress`)・今日の1問を解いたか(`PuzzleProgress`)から決め、`refresh()` のたびに掛け直す |

## 10.10.2 メニュー画面群の手触り(GameDesign.md 9章「操作への反応」)

同じ方針。実装済み。

| 反応 | 持つ場所 |
|---|---|
| 画面遷移の横移動 | `ScreenTransitionFx`(`Main._show_only()` の中)。`_show_only()` は進む/戻るを知らないため、`back_pressed` 経由の遷移だけを `going_back = true` で逆方向にし、それ以外は「進む」で揃える |
| Esc / 右クリックで戻る | `Main._unhandled_input()`。現在の画面が `back_pressed` を持てば発行。対局画面は自前で使うため対象外 |
| Escでモーダルを閉じる | `EscClose.attach(host, close)`(`scripts/ui/esc_close.gd`)をモーダルの `_ready()` で付ける。`host` が見えている間だけ `_unhandled_input` でEscを受けて使い切る。手前のノードほど先に受けるため、重なったモーダルは手前から閉じ、下の画面の「戻る」や選択の取り消しへは届かない。付けないもの: 選ぶまで閉じられない札(遠征の束・恩恵・工房・`CardChallengeResult`・`WaitingCpuPrompt`)。`ConfirmModal` はキャンセルを持つときだけ、`CardDeckFilter`・`CardDeckPeek` は自前で受ける |
| ボタンの押し込みを深く | `CodedButtonStyle` の `State.PRESSED`(ハイライトの明度をもう一段落とし影を1px増やす。全ボタン共通の定数1つ) |
| ヘッダータイトルの着地 | `ScreenHeader` が `title_label.position.y` を -2 → 0 |
| 絵が矩形から矩形へ飛ぶ(一覧⇄棚 / 品⇄砂金チップ / ミッション受取) | `CardFlightFx.play(texture_or_control, from_rect, to_rect, duration)` の1メソッド。画面ごとに専用クラスを作らない。**演出の完了を待たずに配列操作は即座に行い、見た目だけが追いかける** |
| ホームのタブの横滑り | `_select_tab()` のフェードへ、タブの並び順で符号を決めた横移動を足す |
| `HomeTile` のホバー浮き / 副題の光り | `HomeTile` 自身(`mouse_entered`/`mouse_exited`)/ `refresh()` の呼び出し側が前回の文字列と比較して `flash_subtitle()` |
| 砂金チップの着地 | `DailyMissionPanel` が `CardFlightFx` で飛ばしてから `CurrencyChip.bump()` |
| デッキ編集の入らない札の返事 / 縦の飛翔の着地 / タブ・棚リストの切替 | `WorkshopStockItem.refuse()`(首振りは `RefuseShake` と同じ値)・`CardDeckEditorScreen._bump_count()`(縦はタブ・横は枚数表示の跳ね)/ `_tab_landing_rect()`(組立台が見えないとき着地先をタブのボタンにする)/ `_fade_in()` |
| デッキ編集の「2/2」の跳ね / 30枚の光り / 絞り込みモーダルの膨らみ | `WorkshopStockItem.count_punch` / `CardDeckShelf.glow_amount`(`rebuild()` で30に達した回だけ)/ `CardDeckFilterModal` の開始スケールをボタン矩形に合わせる |
| 図鑑のページめくり / ホバー傾き / 並び替えのスライド | `AlmanacPage.turn_to(card)` / `_gui_input()` 近くの tilt Tween / 左ページの一覧も「位置は Tween で滑らせる」方式 |
| ショップ・アカウント | 購入は `CardFlightFx` で品→チップ → 残高更新 / 見本(`AccountTablePreview`)の `bump()` / 買えない品は `enabled=false` の間 `MOUSE_FILTER_IGNORE` |
| 一覧の段差フェードイン / 削除の縮小 | `list_reveal_fx.gd` の `stagger(items, step=0.03, max_staggered=8)`(9件目以降は同時)/ 画面側が `scale` を0へ縮めてから配列から取り除く |
