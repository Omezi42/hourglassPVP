# 4.0 対局画面

子がすべてコード描画の `Control` で Inspector から編集する値を持たないため、`.tscn` を作らず
`CardMatchScreen` の中で組み立てる。**画面本体(`card_match_screen.gd`)と `CardView` は1000行の上限に
届かないよう、機能は `_screen` / `_view` 参照を持つ `RefCounted` か static の描画ヘルパへ切り出す**(11章)。

## クラス一覧

| クラス | 責務 |
|---|---|
| `CardMatchScreen` | 全体を並べ `MatchState` と同期し、操作を受ける。**自分の1手は必ず `_perform()` を通す**(適用と送信を1箇所に集め、送信し忘れる経路を作らない)。`_finish_action()` が演出の状態を見て `refresh()` の時機を決めるため、**`_perform()` の呼び出し元で `refresh()` を重ねて呼ばない** |
| `CardMatchBuild` | 画面の子を生成する。`CardMatchTouch` / `CardMatchHandLayout` / `CardMatchCpu` / `CardMatchPointer` は `_build()` より先に生成する(組み立て中に駒・タイマー・結果パネルのシグナルへ接続されるため) |
| `CardMatchGeometry` | 座標系の問い合わせ(`hp_bar_center()` / `slot_center()` / `playable_hand_rects()` / `end_turn_button_rect()`)。`CardMatchScreen` の座標定数を読むだけ |
| `CardView` / `CardViewPaint` / `HandCardPaint` | 駒・札1枚の表示。`Mode.HAND`(枠あり・コスト左上/紋章の印右上/攻撃力左下/体力右下)と `Mode.BOARD`(枠なし・台座の上の砂時計・攻撃力左下/体力右下)。**砂術は `Mode.HAND` の中の分岐**(`is_spell` で器の代わりに砂の模様・攻撃力と体力のバッジなし。`Mode.SPELL` は作らない——場での見た目が存在せず、`BOARD` との組み合わせという有り得ない状態を表現できてしまう)。守護の輪は `guard_frame`(場だけ true)。状態(`health_punch`/`attack_punch`/`unselect_amount`/`counter_offset`/`spark_amount`/strikeの offset・angle・flash)は `CardView` が持ち、描画は `CardViewPaint`(台座・紋章の印・バッジ・予測)と `HandCardPaint`(手札の面)が担う。いずれも第1引数に `CardView` を取る |
| `CardViewPose` | 場の駒の拡縮。倍率は `target_factor()` が1つに決める(押下0.97 > 身構え0.92 > 選択・ホバー・ドラッグ元1.06)。1本の Tween で動かし、倍率の入力が変わるたびフレームの終わりに1度だけ評価する。支点は台座の中心を軸にしたのと同じ見た目になるよう `pivot_offset` を逆算する(盤の配置は駒の中心軸の縮尺 `base_scale` を前提にしているため `position` は触らない)。攻撃の演出中は動かさない。`CardView.operable`(自分の手番の自分の駒)のときだけホバー・押下・選択で動く |
| `CardViewText` | 駒・札の名前とキーワードの行の描画。幅に収まるまで字を縮め(`centered()`)、場の駒のキーワードが字の下限を割るときは語の境目で2段に折る。手札の文字(`HandCardPaint`)も `centered()` を使う |
| `CardViewStrike` / `CardViewFlourish` / `CardViewSandFx` | 攻撃の4段の段取り / 相打ちの反撃(`play_counter()`)とドローの合図(`play_spark()`)の Tween / 砂の動き(`play_shatter()` 消える・`play_drop()` 落ちる・`play_raise()` 戻る)の Tween と描画。`CardView` に同名の薄い委譲を残す。場の駒の器は `CardArtLayer` が子に持つ `HourglassVessel`(10.19節)が描く。`CardViewSandFx` は絵の上へ重ねるため、場の駒は `CardArtLayer` が、手札は `CardView._draw()` が `draw()` を呼ぶ |
| `CardArtLayer` | 場の駒の背面へ敷く2枚の子ノード(台座の面 / 砂時計の絵+閃光+砂の演出。`show_behind_parent` で親の輪・銘板・数字の下)。攻撃の演出は絵の層の `position` / `rotation`(支点 `pivot_offset`)だけを動かし、`CardView` 全体は描き直さない。親が描き直すたびに2枚へ `queue_redraw()` を渡す。`CardViewSandFx.draw(canvas)` は場の駒では絵の層から呼ぶ |
| `CardUnitFx` | `CardView` の子として重ねる演出のうち盤面の状態を参照しないもの(着地 / 崩落 / 毒砂の溶解 `play_melt()` / 硝子の閃光 / `play_recall()`)。崩落は `CardData` を受け取り絵と矩形をその時点で控える(次の同期で `card` が null になるため) |
| `CardDragPreview` / `CardDragArrow` | ドラッグ中に指へ付いてくる絵(手札と砂術だけ。場の駒の攻撃ドラッグでは作らない。速度から傾き。砂術は紋章を運び、離せば撃つ間は琥珀色に光って縮む)/ 攻撃ドラッグの駒→指先の矢印(自分の場の駒のときだけ。狙える相手の上では太くなり先端が駒へ吸い付く)。指の下の相手は `CardMatchTouch.tick_attack_drag()` が毎フレーム判定して身構え・予測・吸着へ流す(ドラッグ中は `mouse_entered` が来ない)。成立せず放したときだけ0.1秒で落とす |
| `CardMatchHandLayout` | 手札の並べ方。**位置は代入せず Tween で滑らせる**。ホバー中の両隣を避け、相手の手番で沈める |
| `BoardTable` / `PlaymatLibrary` / `PlaymatPaint` | 卓(木の額 / マット2枚 / レール)。マットは `clip_contents` の子層(`MatLayer`)として敷く(模様が卓の外へ漏れる)。**卓とショップの見本で同じ描画関数を通す**。既定は `NONE_ID`(何も敷かない) |
| `MatchBackdrop` / `ActionColumnLayout` / `ActionColumnPanel` / `RoundActionButton` / `TurnClockDial` / `FlipRightGauge` | 再構築(10.10.0節)で足した下地・行動の列の並び・行動の列の地・丸ボタン・持ち時間の時計・反転権の粒の札 |
| `PlayerInfoBar` | 片方の情報帯。板を持たず真鍮の器具(メダル / 名札 / HPの器 / マナの計器 / 山の札)を並べる。`hp_bar_rect()` 等の座標の問い合わせ、`highlight_cost()` / `spend_toward()`(ピップの光と吸い込み)、`drop_handler`(HP帯へのドロップ。`targetable` のときだけ受ける)、`show_emote()` |
| `CardMatchSelection` | いま選んでいるもの(手札 / 自分の枠 / TARGETING / FLIP_RIGHT / 未選択)と `hover_target`(`NO_HOVER` / `FACE` / 相手の枠) |
| `CardMatchPointer` | 駒へのホバーを詳細・手札の並び・対象の光・マナのピップ・攻撃の予測(`set_hover_target()`)へ配る受け口と、右クリック/Escでの選択の取り消し(`cancel_selection()`)。右クリックは駒の上でも効くよう `CardMatchScreen._input()` から、Escはモーダルの「閉じる」を先に通すため `_unhandled_input()` から、何もない所の押下は駒やボタンに受け止められなかったものだけが届く `_gui_input()` から渡すだけ。選んでいる手札をもう一度押したときの取り消しは `CardMatchTouch.on_hand_pressed()`。**Space = ターン終了**も `_input()` から受け、対局中は必ず使い切る(フォーカスを持ったボタン=最後に押した投了などへSpaceを届かせないため)。重ね物(マリガン・ログ・墓地・メニュー・エモート)が開いている間と押しっぱなしの連続は受けない |
| `CardMatchTouch` | 盤面と手札を押す/ドラッグする受け口。分岐だけを持ち、適用は `MatchState`、段取りは `CardMatchSpell` / `CardMatchEffectTarget` / `CardMatchFlipRight` へ渡す |
| `CardMatchSpellDrag` / `CardSpellAim` | 砂術をドラッグして撃つ操作(GameDesign.md 9章「砂術」)。手札の上端(`layout.hand_area` の上端)を越えたかを毎フレーム見て(`CardMatchScreen._process()` から `tick()`)、対象を取るものは `CardSpellAim`(卓の左に構えた札と矢印のオーバーレイ)、取らないものは指先の `CardDragPreview.set_armed()` へ切り替える。指している対象は駒の矩形で自分で判定する(ドラッグ中はホバーの合図に頼れない)。落とし先の無い所で離したときはドラッグの終わり(`end()`)で撃つため、ドロップと終わりの二重の発動を `_done` で止める。撃つ直前に紋章の出どころを `CardMatchEffectStrike.note_spell_origin()` へ渡す |
| `SpellForecast` | 砂術を撃った後の予測。対局の写し(`fork()`。`MatchState` は公開メソッドの上限のためここに置く)へ実際に撃って、体力が変わる駒を返す。カードごとの計算を持たない。ランダムな効果(`random_target`)は乱数の状態まで写すと本物の結果が漏れるため空を返す |
| `CardSpellReveal` | 自分のドラッグ以外で撃たれた砂術(相手・リプレイ・観戦)の札を卓の中央に大きく出す。`CardMatchEffectStrike` が `spell_cast` で出し、終わるまで紋章の発射を `_queue()` で持ち越す(終わりの `finished` で `flush()`) |
| `CardMatchSpell` / `CardMatchEffectTarget` / `CardMatchFlipRight` | 砂術(離して撃つ `release()` / 対象へ撃つ `cast_at()`)/ 設置効果の対象選択 / 反転権 の段取り。反転権のボタンは再生・観戦の「戻る」と同じ位置(両者は同時に見えない)。反転権は `_build()` の中で重ね物(マリガンの暗幕など)より先に作る(後から足すと暗幕より手前に描かれる) |
| `CardMatchTargets` | 置ける枠・殴れる相手の強調、相打ちの予測(`refresh_own_preview()`)、反転・ターン終了の予測(4.0.2節)、身構え(`CardView.brace`) |
| `CardMatchDetail` | 詳細パネルの出し消し。出してよい状態か(対象選択中・マリガン中・演出中でない)、消すまでの猶予(`HIDE_DELAY`)、置き場(`CardDetailPanel.place_near()` に収める範囲を渡す。縦は指している駒・札の矩形(`_anchor`)と反対側の半分、`CardMatchLayout.rail_band`(レールのボタンの外接矩形)を除いた範囲の縦の中央。倍率は範囲の高さへ収まるまで `MIN_PORTRAIT_SCALE` まで詰める。長押しは `show_fixed(card, anchor)`)。駒を持たない所(直前の手の列・ログ)からは `hover_card(card, off_board)` で出す(ログからは `off_board = true` で出し、盤面の状態で引っ込めない)。**`CardMatchScreen` の const を const から参照しない**(読み込みが循環して起動が固まる。11章) |
| `CardMatchMulligan` | マリガン画面。選んだ枚数を `mulligan_confirmed(indices)` で返し、適用は `MatchState`。札の列の奥の光は `MulliganStageLight`、選んだ札へ重ねる引き直しの印は `MulliganPickMark`(アイコンは `assets/ui/icons/redraw.png`)(札の子ノード。`_draw()` は子より背面のため)。開くときは先に先手・後手の一文を中央で見せてから見出しの上へ移す(`_start_order_intro()`。誘導対局の `picking_disabled` では省く)。札の姿勢(ホバー・押下・沈み)は `_pose()` が位置と拡大を1本の tween で決める。確定後と誘導対局では札の `mouse_filter` を IGNORE にして反応を止める。`close()` は暗幕ごと畳む演出で、即時に閉じるなら `close(true)`。盤面の操作可否は `is_open()`(畳んでいる間は開いていない扱い) |
| `CardMatchLog` / `CardMatchLogBlock` / `CardMatchTurnFeed` | ログ(記録とモーダルを同じクラスに持ち、実況と読み返しの文を一致させる。行ごとに文・種別・手番・ターン番号・HPの増減・「」の出現順のカードを控える。ターンの区画・種類の札・字下げは `CardMatchLogBlock` が組み、カード名は `RichTextLabel` の `[url]` で色付け・ホバー詳細にする。HPの数値は文から読み取らず控えた値を使う)/ 手番バナーと相手の1手の実況(`CardMatchLog.describe()` から引く)。対局開始の幕は状態を持たない描画役 `CardMatchStartCurtain` へ経過秒を渡して描かせる(砂粒の軌跡は添字から決め、描き直しで揺れないようにする)。オンライン対戦の相手の段位と主な弾は `CardMatchOnline.start()` が `FoeStanding.note()`(`scripts/logic/foe_standing.gd`。段位は `AccountService.fetch_profile()` の `rank_tier` / `rank_season`、テーマは相手のデッキの `CardData.set_id` の最頻)で作って `CardMatchScreen._foe_note` へ置き、幕が相手の名前の上へ描く |
| `CardMatchStrike` / `CardMatchShake` | 攻撃の演出の進行役(被ダメージ・音を当たる瞬間まで持ち越す)/ 盤面の揺れ |
| `CardMatchEffectStrike` / `EmblemStrikeFx` | 設置効果・トリガーの紋章の進行役 / 紋章が飛ぶ演出そのもの(独立したオーバーレイ) |
| `CardMatchEffects` | 攻撃以外の演出の進行役(着地 / 崩落 / 硝子の閃光 / ドローと疲労の山札 / 砂へ還す)。`MatchState` のシグナルだけを見る |
| `CardFlipBeam` | 反転の光の筋と駒の裏返り(`play_flip()`)。独立したオーバーレイ(`Control._draw()` は子より背面のため画面側で描くと卓に隠れる) |
| `CardMatchSound` | 対局中の効果音。**画面側の操作ではなく `MatchState` のシグナルだけを見て鳴らす**(自分の手・CPU・オンライン・再生のすべてが同じ経路を通る) |
| `CardMatchResult` / `CardMatchOutcome` | 結果パネル / 終局後の後始末(リプレイ保存・砂金・戦績・ミッション・記録) |
| `CardMatchFinale` / `HpVesselFx` | 決着の瞬間(10.10.3節)。終局の後始末は即座に済ませ、結果パネル・パズル・ソロの締めは手の演出が終わってから出す / HPの器のひびと砕け |
| `CardMatchReset` | 対局をまたいで残る表示・進行役を片付ける(`_reset_for_new_match()` の中身) |
| `CardMatchCpu` | CPU戦の進行。`start_cpu_match()` の中身(棋譜の用意・マリガン)、思考の間合い(`schedule()` / `on_turn_started()` / 同じ手番の続きの `on_actions_settled()`)、1手の適用(`take_action()`)、「もう一度」(`rematch()`)。戦略・タイマー・棋譜(`_cpu` / `_cpu_timer` / `_cpu_record`)は画面が持ったまま、他の進行役と同じく直に触る |
| `CardMatchReplay` / `CardMatchOnline` / `CardMatchPuzzle` / `CardMatchSolo` / `CardMatchTutorial` | 再生コントロール / オンラインの3入口 / パズル / ソロ / 誘導対局。いずれも `_screen` 参照の切り出し |
| `CardMatchEmote` / `EmotePopupPanel` / `EmoteBubble` | エモート(6.6節) |
| `CardMatchAlert` / `CardMatchDamageAssist` / `CardMatchActionHistory` | 残り15秒の焦燥演出 / 打点アシスト / 直前の手の列 |
| `CardDetailPanel` / `CardEffectPreview` / `CardEffectPlan` | カード詳細と能力の実演(4.0.4節) |
| `CardPileViewer` | 墓地の中身(同じカードは1枚にまとめ枚数バッジ) |

## 4.0.1 寸法と描画

- **右端148pxは行動の列**(横)。盤面・情報帯・手札はその手前で止め、両情報帯は同じ幅にする
- 座標は `CardMatchLayout` が横・縦の2組で持ち、`CardMatchArrange` が置く(4.7節)。`CardMatchGeometry` は置かれた部品から読むだけ
- **手札は `CardView.HAND_SIZE_PX`(118x158)を基準に、各部を比(`_hand_scale()`)で決める**(固定値だと辞書のように小さく置いたとき名前がはみ出す)
- **砂時計の絵は枠へ引き伸ばさず縦横比のまま収める**(`_fit_art()`)。キャンバスは400x513(`state_falling` だけ415x532)で、**倍率は3状態のうちいちばん高いキャンバスを基準に共通化する**(状態ごとに割ると `falling` へ切り替わった瞬間だけ縮む)。ドラッグのプレビューも同じ大きさ
- **相手の列は0.92倍**(`CardMatchLayout.FOE_ROW_SCALE` を `CardView.base_scale` に掛ける)。`pivot_offset` を中心に置き `position`/`size` は変えないため、座標の問い合わせ・ドラッグの当たり判定は等倍のまま扱える
- **選択中の枠は水色、守護の枠は真鍮色**と系統を分ける
- **「反転」ボタンは選んだ駒のすぐ下**(`_flip_button_position()`、高さ `FLIP_BUTTON_SIZE`)。上へ出すと相手の駒へ重なる
- 総手数は `MatchState.turn_count` をそのまま使う(UI側で数えるとCPU同士・再生で0になる)
- **ログは結果パネルより後に `add_child()`**(終局後も上から開けるように)。エモートのUIはさらに後なので終局後は隠す

## 4.0.2 操作

- **詳細のホバー**: `CardDetailPanel` を `interactive = false` で使う(語のボタンと実演を持たないため、外れたら消える形が成立する)。幅340px(`compact_width`)。ホバーの受け口は `CardMatchPointer.on_view_hovered()` / `on_view_left()` にし、その時点の `_detail` を読む(`_detail` は `_build()` の途中で作るため、生成時に束ねると空の参照を掴む)
- **攻撃の予測**は `MatchState.combat_preview()`(盤面を変えずに計算。判定の順序は `_resolve_unit_combat()` と同じ:硝子→毒砂)が返し、`CardView.preview_health` へ出す。攻撃側は狙える相手が複数だと定まらないため**最も自分が削られる組**を出し、指している相手(`hover_target`)がある間だけその1組に置き換える。切り替えは相手の駒の `hovered`/`mouse_exited` と情報帯の `mouse_entered`/`mouse_exited` から。Godotはドラッグ中も enter/exit を出すため経路を分けない
- **反転・ターン終了の予測**は `TurnForecast.flip()`(反転後と、この手番の終わりの値)/ `doomed_slots()`(砂の落下で割れる枠)が返す(`MatchState` は公開関数の上限に達しているため静的クラスに分けた)。どちらも `CardInstance.ticked()`(静止・`sand_drop_count` を反映し、値を書き換えない)で数え、`tick()` も同じ関数を通す。**落砂の効果は含めない**。表示は「反転」ボタン・「ターン終了」ボタンの `mouse_entered`/`mouse_exited` から `CardMatchTargets.show_flip_forecast()` / `show_turn_end_forecast()` / `clear_forecast()` を呼び、`CardView.flip_preview`(バッジ下の札。`CardViewPaint.flip_preview()`)と `crack_preview`(ひび。`CardViewPaint.crack()`)+ 既存の「破壊」の予測へ出す。離れたら攻撃側の予測を `refresh_own_preview()` で組み直す(ひびの「破壊」が上書きしているため)
- **ドラッグ**: `CardView._get_drag_data()` / `_drop_data()`、枠側は `drop_handler`(Callable)。手札は放されたら押して選ぶ経路と同じ `_play_selected()` へ合流(設置効果の対象選択もそのまま働く)。攻撃は `draggable` な自分の駒の `drag_started` で押したのと同じ選択状態を作り、相手の駒(`on_foe_slot_drop`)か HP帯(`on_face_drop`)で `_attack()` へ合流
- **タッチのゆらぎ吸収(`PressTracker`)**: 8px の許容マージン(`SLOP_MARGIN`)。`InputEventScreenTouch` も受ける
- **設置効果の対象選択**は `CardMatchSelection.TARGETING`。枠まで決めた時点で止め、相手の駒を押すと `play_card()` の `target` へ渡す。相手の場が空ならそのまま出す。案内は行動の列へ出す(盤面へ重ねると対象の駒を隠す)
- **2段の対象選択**(GameDesign.md 9章): 味方も選ぶ札かは `CardMatchEffectTarget.needs_ally_pick(card)`(移す先を取る汲砂の刻の効果と戦わせる効果)、選べる味方は `ally_candidates()`(設置する枠を除く)が決める。1段目で相手を選ぶと `CardMatchSelection` が相手の枠を控えて2段目(`TARGETING_ALLY`)へ進み、味方を押すと手の `target` に `CardDuelEffects.OWN_SLOT_KEY` を足して `play_card()` / `cast_at()` へ渡す。候補が1体なら2段目を飛ばしてその枠を載せ、0体なら載せない。2段目で他を押す・右クリックは1段目へ戻す。
  表示は `CardView.pinned`(台座の層に金の輪 + 左上の「1」の札)・2段目の味方の上でだけ引く砂粒の弧(盤面の手前の重ね物)・`CardMatchStatus` の案内の段ごとの文言
- **対局の入口**: `Main._request_battle()` が導線を `Callable` として控え、デッキ選択画面(`CardDeckListScreen` の PICK)で選ばれたら `CardDeckSave.set_selected_index()` を書いてから呼ぶ。保存デッキが無いときだけ選択画面を挟まない。CPU戦は `start_cpu_match()` → `CardMatchCpu` が `Timer`(`CPU_THINK_SECONDS`)→ `CardCpuStrategy.choose_action()` を1手ずつ

## 4.0.3 演出の仕組み

**ロジックは演出を待たない。**`MatchState` は即座に解決し、演出は結果を後から見せる(演出の完了へ依存させると再生・観戦・CPUの連続着手が尺に縛られる)。

- **砂の演出は2種類のシグナルで受ける**: 被ダメージ `unit_damaged` → `play_shatter()`(砕けて散る・赤)、ターン終了 `unit_ticked` → `play_drop()`(下へ流れる・琥珀)。相乗りさせない
- **攻撃**は `CardView.play_strike()`(1本の `Tween`、絵の層 `CardArtLayer` が上端を支点に `rotation` で振れる。駒本体の `pivot_offset` は拡縮に使うため触らない)。防御側は当たった瞬間に `play_shatter()` + 小さな揺れ + **攻撃力が1以上なら `play_counter()`**(台座正面の紋章を攻撃側へ突き出す。向きは `CardViewStrike` の `side_x` と同じ符号)。`CardMatchStrike.capture()` が**適用前に**防御側のユニットと攻撃力を控える(適用後は消えている可能性がある)
- **揺れ(`CardMatchShake`)**: `bind()` した卓と場の駒だけ。基準位置を控えて `base + offset` を書く(毎フレーム足すと累積する)ため、毎ターン並べ替わる手札は対象にできない。強さは攻撃力から、上書きは大きいほう
- **反転**は `CardFlipBeam.play_flip(self, target_side, slot, actor_side)`。通常の反転は持ち主=手を出した側だが、反転権(`flip_right_used(actor_side, target_side, slot)`)では別々の値になりうるため第4引数で向きを渡す。届いたら `view.play_flip()` + 銘板の `play_spark()`
- **反転の数字は回り切るまで据え置く**: 状態は手を打った瞬間に入れ替わるため、`CardFlipBeam.play_flip()` と `CardMatchEffectStrike._hold_spins()` が `CardView.hold_stats()` を呼び、回転の進捗が `FLIP_SWAP_AT`(真横)に達したら新しい値を描く(筋が飛ぶ間に数字だけ先に変わらないように)
- **光の筋(`CardFlipBeam`)は `_beams` の配列**で同時に何本でも出せる。進捗は Dictionary の要素に置く(ラムダは外側のローカル変数を値でキャプチャする。11章)。**残っているのは通常の反転とドローの山札→手札だけ**
- **`CardMatchEffects` は `MatchState` のシグナル(`unit_played` / `unit_destroyed` / `unit_shielded` / `cards_drawn` / `fatigue_damage` / `effect_drawn` / `unit_returned`)だけを見る**。攻撃の演出中のぶんは `_defer()` で当たる瞬間まで持ち越し、`CardMatchStrike._on_impact()` が `effects.flush()` / `sound.flush()` / `effect_strike.flush()` を呼ぶ
- 破壊は「絵を縦に3つへ割って左右へ落とす」。硝子の割れは `MatchState` が受ける前の `glass_intact` を控えて消えたときだけ `unit_shielded` を出す(与ダメージ0では判別できない)

**紋章の演出(`effect_struck` / `effect_struck_many`)**

- `CardEffectResolver._apply()` は、対象が単体(`ENEMY_UNIT` / `ALLY_UNIT` / 相手プレイヤー)なら `effect_struck`、相手全体の打撃(`ALL_ENEMY_UNITS` × `DAMAGE_UNIT`/`DROP_SAND`)と味方全体の恵与(`ALL_ALLY_UNITS` × `ADD_TOTAL`/`ADD_ATTACK`/`DROP_SAND`/`GRANT_KEYWORD`)なら `effect_struck_many`(`targets: Array`)を、**状態を変更する直前に同期的に**発行する。`EmblemStrikeFx` は `play()`(単体)と `play_many()`(複数)を持ち、進捗は全飛翔で共有する
- **型(`style: EffectVisualStyle`)は `_apply()` の分岐が決める**: `DAMAGE_UNIT` / `DESTROY_UNIT` / 相手への `DAMAGE_PLAYER` / `DAMAGE_PLAYER_PER_ENEMY_UNIT` = `STRIKE`、`ADD_TOTAL` / `ADD_ATTACK` / `GRANT_KEYWORD` / 自分への `HEAL_PLAYER` / `HEAL_PLAYER_PER_ENEMY_UNIT` = `DESCEND`、`SILENCE` = `DRAIN`、`SWAP_STATS` = `SPIN`(届いたら対象の `play_flip()`)、`RETURN_TO_HAND` = `RECALL`、`INVERT_PLAYER_HP` = `SPIN` を自分のHPバーへ、出どころが `SPELL`/`DEATH` の `DRAW` = `PULSE`(飛ばずにその場で光の輪)、`SUMMON` = 置く先の空き枠へ `DESCEND`、`ADD_CARD_TO_HAND` = 受け取る側の情報帯へ `DESCEND`。型ごとの尺・弧・色・輪は `EmblemStrikeFx` が持つ。**盤面を揺らすのは `STRIKE` だけ**(被ダメージが無ければ既定値4)
- **出どころ(`origin: EffectOrigin`)**は `resolve()` の入口で1度だけ決める: `_slot_of()` が枠を返せば `UNIT`(駒の中心から即座に)、`hint` に `death_slot` があれば `DEATH`(台座の銘板の位置に `LINGER` の間残ってから飛ぶ)、それ以外は `SPELL`(構えた札・離した位置、または `CardSpellReveal` の札の位置で `RISE` の間浮き上がってから飛ぶ)。対象の解決に使う `from` は演出の出どころとは分けて持つ(`DEATH` で砕けた枠に差し替えると `ALLY_UNIT` の除外や `SELF` が空の枠を指す)
- **受け口は `CardMatchEffectStrike.on_effect_struck*()`**。ここで `_armed = true` にしてから Tween を組む(yieldしないので、直後の状態変更が出す `unit_damaged` の時点で armed 済み)。`CardMatchStrike.on_unit_damaged()` / `on_unit_ticked()` は**先に `effect_strike.busy()` を見て** `hold_damage()` / `hold_tick()` へ渡す(`unit_damaged` の受け口は `_strike` の1箇所のまま、どちらの進行役が持っているかで振り分ける)。`unit_destroyed` / `unit_shielded` は `_defer()` が `strike_busy()`(両方の busy)を見て自動的に持ち越す
- **余砂は崩落を先に見せてから銘板が飛ぶ**。`_destroy_unit()` は `_fire(ON_DEATH)` → `unit_destroyed` の順のため、`CardMatchEffects._on_unit_destroyed()` は `effect_strike.is_death_origin()` なら持ち越さず即座に `play_break()`。**攻撃の演出中に死んだ場合は飛ぶこと自体を着弾まで持ち越す**(`_pending` に積み、`_on_impact()` の `effect_strike.flush()` で出す。この間も `busy()` は真)
- `RECALL` は `MatchState.unit_returned` を `_defer()` で受け、着弾の瞬間に `view.play_recall(card, hand_center(side))`
- **`effect_drawn(source_side, source_slot, count)`** は駒が盤面上にあるときだけ発行し、`play_spark()`(紋章の周りの光の輪)を呼ぶ。armed/持ち越しは持たない(タイミングのズレが実害にならない)。カードの演出を持つカードは `CardMatchEffectStrike.play_drawn()` が静止の型(PULSE)として組み、自分のHPの器を狙って再生する(光の輪は出さない)
- `EmblemStrikeFx.impact` で演出をまとめて出し、`finished` で `_screen.on_strike_finished()`(`refresh()` を含む)。`_finish_action()` は `_strike.play()` に加えて `_effect_strike.busy()` も見る

**カードの演出(GameDesign.md 9章)**

カードごとの演出は**データではなくコード**で持つ(動きがカードごとに違い、値の組み合わせでは表せないため)。

| 置き場所 | 役目 |
|---|---|
| `scripts/ui/signature/moves/{id}_entrance.gd` / `{id}_effect.gd` | 1枚ぶんの演出。`SignatureMove` を継ぎ、`impact_at()`(着弾 / 落ちきる瞬間)・`duration()`・`draw(item, t)` を書く。順に届く演出だけ `reaches(index, t)` を、重く落ちる登場は `heavy_land()` を、専用の音は `sound()` を上書きする。1枚が型の違う効果を2つ持つとき(砂葬の破壊とドロー・キーの反転と総量+3)は、呼ばれた型 `style` を見て描き分ける。相手の駒の数で量が決まる効果(リリーフ)は、出どころから見た相手の駒の中心 `foes` を使う(`CardMatchEffectStrike._play_signature()` が詰める) |
| `SignatureLibrary`(`signature_library.gd`) | カード id → 演出の表。`ENTRANCES`(場に出たとき)と `EFFECTS`(紋章が飛ぶ場面の代わり)。**カードに演出を付けるときはファイルを1つ置いてここへ1行足すだけ** |
| `SignatureFxPlayer`(`signature_fx_player.gd`) | 再生役のオーバーレイ。時間 `t` を通常の尺の秒で進め、`hit(index)` / `impact` / `finished` を出す。短縮版は進みを `SHORT_RATE` 倍速くするだけで、演出側は尺の違いを知らない |
| `SignaturePaint`(`signature_paint.gd`) | 鐘・天秤・歯車の輪・砂の帯・昇る砂粒・雪の結晶・水滴・ばね・槌・火花・時計の文字盤・恵与の金の輪・詠砂の刻の詠み文字(`rune()`。字形4種を番号で選び書き進みの割合を渡す。色 `RECITE` は藤白)・静止の光の輪(`pulse_ring()`)などの絵の部品。2枚目以降のカードで使い回せる形はここへ足す(金床・氷の覆いのように1枚でしか使わない形は `moves/` の側に置く) |

- **詠砂の刻の演出の入力**: 墓地の砂術の枚数は `SignatureMove.grave_spells`(`_play_signature()` が出どころの側の墓地から詰める。グリモアが文字の数に使う。上限6は演出側)。写し詠みは撃ち直す砂術があるときだけ `RECAST_SPELL` の解決の入口で静止(PULSE)の `effect_struck` を出し、不発なら出さない。アーカイブは墓地から戻す効果が `effect_drawn` を出すため `play_drawn()` 経由で、自分のHPの器へは飛ばさず駒の上だけで終える。セージの登場音 `sig_sage` とグリモアの効果音 `sig_grimoire` は `tools/build_sfx.py` が書き出す
- **効果**: `CardMatchEffectStrike.on_effect_struck*()` が `SignatureLibrary.effect()` を引き、あれば紋章の代わりに再生する。対象がプレイヤーなら HPの器の中心を狙う(`slot` が -1。`_on_signature_hit()` は駒の砂を散らさない)。armed・持ち越し・`_on_impact()` は紋章と共通。順に届いた対象は `_on_signature_hit()` が砂の飛散だけを先に出し、揺れ・破壊・効果音は `impact` でまとめて出す。盤面を揺らすかどうかは紋章と同じく型(`style`)が決める
- **1枚が同じ対象へ同じ型の効果を続けて起こしたら1回にまとめる**(`_merges_into_open_job()`)。同じカード・同じ型・同じ対象で、同じフレームに組んだ演出がまだ開いていれば新しく組まない。後の効果の結果は `_gen_for()` がその演出の番号を付け、着弾でまとめて出す
- **演出の最中に起きた演出は後ろへ並べる**(`_signature_queue`)。効果の解決は同期的に入れ子になるため、砂塵嵐のダメージがアンヴィルの被弾を起こすと、砂塵嵐の再生中にアンヴィルの演出が届く。1つずつ番号(`gen`)を振り、持ち越した被ダメージ・砂の移動には **その枠を狙うまだ終わっていない演出のうち最も新しいものの番号**(`_gen_for()`)を付けて、その演出の着弾で出す(`_on_impact(upto)`)。「最新の番号」で付けると、砂塵嵐がアンヴィルの後ろの駒へ与えたダメージまでアンヴィルの着弾へずれる。型は再生する演出ごとに持ち(`job["style"]`)、着弾の瞬間に戻す
- **反転(SPIN)させる駒も被ダメージと同じく持ち越す**(`_spins`)。効果の反転は `unit_flipped` を出さないため、ここで `CardView.play_flip()` を呼ぶ。紋章なら `_gen_for()`、カードの演出ならその演出の番号を付け、順に届く演出(大合唱)は届いた駒から、それ以外は着弾でまとめて返す。反転が反転を呼ぶ連鎖(リバーブ・カノン)でも、返す駒がそれぞれの演出の着弾へ付く
- **登場**: `CardMatchEffects._on_unit_played()` が `SignatureLibrary.entrance()` を引き、あれば `CardView.play_land(heavy_land(), rate)` と再生を同時に始める。`impact`(落ちきった瞬間)で銘板を光らせ、`heavy_land()` なら卓を最大で揺らす。重なっても切れないよう再生役は1回ごとに作って捨てる。専用の音を持つ登場では `CardMatchSound` が置く音を鳴らさない
- **短縮版**: 一度出したカード id を `_seen`(効果)/ `_seen_entrances`(登場)に控え、`watch()`(対局の開始)で空にする
- **専用の音**は `tools/build_sfx.py` の `sig_*` で合成し、打点の秒を演出の定数と揃える。短縮版では専用の音を鳴らさず、`play(move, short, short_sfx)` の `short_sfx`(登場は `PLACE`、効果は無し)を着弾の瞬間に鳴らす
- 規則(実在するカード・1.2秒以内・効果の専用音はコスト6以上)は `emblem_fx_tests.gd` が見張る

## 4.0.4 カード詳細と能力の実演

- `CardDetailPanel` はキーワードを名前と説明の両方で出し、`SUMMON` を持つカードには出るトークンの名前・総量・効果を1行添える。`interactive`(既定 true)のときだけ語のボタンと `CardEffectPreview` を持つ(4.3節)
- **実演(`CardEffectPreview`)は本物の `CardMatchScreen` を `SubViewport` の中で動かし、`CardMatchLayout` の `table_rect` と両者の情報帯を囲む矩形だけを `TextureRect` へ映す**(`size_2d_override` で切り抜き、描く解像度は枠の大きさに合わせる)。対局は `silent`(BGMを切り替えず効果音を鳴らさない。固有演出の音も `SignatureFxPlayer` が親の `silent` を見て止める)・`_interactive = false`・CPUなしで、リーサルパズルと同じく `_reset_for_new_match()` → `_begin_state()` で段ごとに作り直す。勝敗・戦績・ミッションへは何も書かない
- 台本は `CardEffectPlan`(static)。`kinds(card)` が段の並び(キーワード → 効果のトリガー)を、`stage(state, side, card, kind)` が局面の差し替えと指す手(`MatchAction`)の配列を返す。対象は `CardCpuStrategy._effect_target()`、コンボ系は条件どおりの駒を置く。**全カードの台本が合法手であることを `card_effect_plan_tests.gd` が見張る**
- 段の間は攻撃・紋章の演出の終わり(`_strike.busy()` / `_effect_strike.busy()`)を待つ。**カードを差し替えたら世代を進め、古い台本は待ち明けに抜ける**(攻撃の途中で局面を作り直すと駒のワンショット接続が残り、二重接続のエラーになる)。隠れている間は描画も局面も止める。1周ごとに `cycle_finished`(GIFの撮影が使う)

## 4.0.5 デッキ編集・デッキ一覧

- **2カラム**(`GRID_RECT` / `SIDE_RECT`)。高さは `ScreenHeader.CONTENT_TOP` / `CONTENT_HEIGHT` から取り、画面ごとに数えない
- 絞り込みと検索は `CardDeckFilter` / `CardDeckFilterModal` が `matches(card)` として合成し、画面は `changed` を受けて並べ直す。テーマの条件は `theme_matches(card, theme)`(空=指定なし / `THEME_BASE` / `CardSetLibrary` のid)で、チップは `theme_groups()`(`ShopCatalog.pack_ids()` の弾ごとのテーマ)から作る
- **`CardDeckShelf` は1つの `Control` が30枠を `_draw()` で描き、当たり判定を矩形の表として持つ**(30個のノードだと1枚動かすたびに生成と破棄が走る)。枠の数は `MatchState.DECK_SIZE` から実行時に読む(横 `COLUMNS`=6)。空き枠も枠として描き当たり判定にも積む。バッジ半径は `clampf(art_w * 0.20, 8, 13)`。**共有のデッキ表(`CardDeckSheet`)も同じ棚**(`columns=10` / `readonly=true`)
- **`CardDeckList` は同じ場所へ出すリスト表示**(1種類1行・1列・行の高さ固定。`ScrollContainer` の中に置き、種類数から `custom_minimum_size.y` を決める。行は `PressTracker` で離したときに確定し、指のスクロールで戻さない)。シグナルと `global_rect_for_card()` は `CardDeckShelf` と同じ形で、画面は見えている方を `_deck_rect()` で選ぶ。どちらを出すかは `UiState.deck_as_list()` に保存
- **カードを並べる画面(`CardDeckShelf` / `CardDeckList` / `WorkshopStockItem` / `AlmanacEntry`)の攻撃力・体力の丸は `CardStatBadge.pair()` が描く**(場に出た時点の値。砂術は体力の位置へ「術」だけ)。紋章(`EmblemSeal`)は右上、手札の札(`HandCardPaint`)と同じ四隅
- **工房の面は夜の藍の幕を掛けた板壁の上の硝子の面**(在庫棚・組立台。`WorkshopBackdrop` が描き、小見出しは金の字 + `UiKit.hairline`)。組立台の中の棚・リストの行・名前欄は面の中へ沈めた区画(`UiKit.well`)、棚板は藍の天板と真鍮の帯。硝子の面の中へ硝子の面を入れないため(`CardStatBadge.cost_diamond()` がコストの菱形を描く)
- デッキ一覧の札(`CardDeckCase`)は名前と要約を札の上半分へ寄せ、要約と下のボタンのあいだに8px以上空ける
- ショップの一覧(`CardShopScreen` の中央)は品のタイル(硝子)を場所の壁の上へ直に並べ、パネルの面を持たない(面の中へ面を入れないため)。選んだ品の枠は水色の線
- 詳細は `interactive = false` で幅400px、`CardDetailPanel.place_near()` で置く(`MOUSE_FILTER_IGNORE` でホバーを奪わない)
- 一覧のカードは `CardView.badge` で「2/2」。保存は30枚ちょうどのときだけ。編集画面は必ず一覧から `open(index)`(-1は新規)。デッキ名の入力欄は編成中の欄の上端
- **テーマ既定の見た目も硝子の言語**(`main_theme.tres`。`CodedButton` / `CodedPanel` を通さない素の `Button` は `img_wide_text_*`、`Panel` / `PanelContainer` は `content_panel.tres`、字は全状態でオフホワイト。素の部品が出ても古い見た目にならないため。TabBar / TabContainer は除く)
- デッキ一覧・対局前の選択は `CardDeckListScreen` 1つが `Mode`(MANAGE / PICK)で兼ねる(4.5節)

## 4.0.6 シーン構成

```
Boot                         # 起動シーン。タイトルだけを出し、残りを裏で読んでから Main へ引き渡す
Main
├── TitleScreen              # Boot から adopt_title() で受け取る
├── HomeScreen               # 1画面(上段=ミッション・対戦する・ソロモード / 下段=そろえる)
├── AccountScreen
│   (対局画面を除く各画面は先頭の子として共通の ScreenHeader を持つ)
├── CardMatchScreen          # 対局・再生(コードで組み立てる)
├── CardDeckListScreen / CardDeckEditorScreen / CardListScreen
├── RuleScreen / KeywordDictScreen / ScreenGuideScreen
├── CardSoloMapScreen / CardRoomScreen / CardRankedMatchScreen
└── CardShopScreen / CardStatsScreen / CardRankScreen …
```

v1.0(位相制)の画面・クラス・`data/hourglasses/*.tres` は削除済み。

- `Boot`(`scenes/boot.tscn`、起動シーン):`TitleScreen` だけを出し、`scripts/boot/script_load_order.gd` の順に1フレーム12msずつスクリプトを `load()` し、続けて `CardLibrary.load_step()` でカード全種の定義を同じ予算で読んでから `main.tscn` を生成し、`Main.adopt_title()` でタイトルを渡す(Godot は class_name を参照するたびに参照先を解析するため、一度に読むと何も映らないまま十秒近く止まる)。読み終える前に押された開始・アカウントは預かり、`show_loading()` で進み具合を出して、引き渡した後 `warm_up()` を待ってからシグナルを出し直す。`Main.warm_up()` は対局画面まわりのコンパイル(下記)と生成・場の砂時計のガラスのコンパイル(10.19節)・ホームの初回描画(不透明なタイトルの裏で数コマ見せる)・デッキ編集と砂時計一覧の生成と2回の描画(作る・開く・描くを別のコマに分ける。初めて開いたコマで札の飾りと文字を一度に描いて止まるため。2回描くのは `ShapeCache` が2回目に形を控えるため。10.10節)を済ませ、押した後の演出や画面を開く瞬間が止まらないようにする。`Boot` は `Main` の型を書かない(書くとその時点で全画面がコンパイルされる)
- `script_load_order.gd` は生成物(`tools/gen_script_load_order.gd`。`main.tscn` から辿れるスクリプトを参照される側から順に `PATHS` へ、`CardMatchScreen` からだけ辿れるものを `MATCH_PATHS` へ並べる)。`check.sh` が毎回作り直す。漏れがあっても `main.tscn` を読むときにまとめてコンパイルされるだけで壊れない
- **`CardMatchScreen` は裏読み込みに入れない。**部品を含めて約200本あり、起動の前に読むとタイトルを待たせるため。`Main` は型を書かずパスで読み(`_match_screen()`、初めて要るときに生成する)、`Boot` の引き渡し直後に `Main.warm_up()` が `MATCH_PATHS` を1コマ12msずつ読んでから作る。**部品は `CardMatchScreen` を型で持たない**(`var _screen: Control` で受け、メンバはそのまま `_screen.state` のように引く。値を受けるローカルは `var state: MatchState = _screen.state` と型を書く)。部品が親を型で持つと部品と互いを参照する輪になり、どれか1本を読むと輪ごと1コマでコンパイルされる(デスクトップのヘッドレスで約2秒)。生成器は `CardMatchScreen` が輪に入っていたら失敗で終わる。**起動経路のスクリプトに `CardMatchScreen` の型を書かない**(書くと対局画面が裏読み込みへ戻る。生成器が失敗で終わり `check.sh` が落ちる)。能力の実演(`CardEffectPreview`)も対局画面をパスで読み、見えている間に初めて実演するときに作る(詳細パネル・キーワード辞書を組み立てた時点で作ると、`warm_up()` が分けて読む前に1コマでまとめてコンパイルされる)
- 引き渡しから `warm_up()` の完了までの1コマの停止は `tools/boot_stall_probe.gd` で測る。どれも1つの単位で、長いのはデッキ編集の初回の描画と対局画面まわりの1本のコンパイル(`SignatureLibrary` など。デスクトップのヘッドレスで約0.6〜0.7秒)。引き渡しのコマはホーム・アカウント・ランクマッチの組み立てで約0.4秒
- 裏読み込みの1本の最長(デスクトップのヘッドレスで約0.4秒)はアカウント同期の15本の輪(`AccountService`・`AccountSyncService`・`NetSession` と、保存のたびに同期を呼ぶ `CardDeckSave` などの保存先)。次いで `CardView` と部品の10本の輪、輪でない `main.gd` 単体(約0.25秒)。残る輪はどれも切り出した部品が親を型で持つ形で、切っても最長は `main.gd` の水準までしか縮まないため切らない
- `Main` を単体で生成したとき(テスト)は自分で `TitleScreen` を作る
- `TitleScreen`(`.tscn`):背景・ロゴ・開始の導線だけを持ち `start_requested` を出す。ロゴは `assets/title/logo.png` があればそれ、無ければ `TitleLogo`(コード描画。縁と落ち影は自身が、金箔の面は部品ごとの子 `FoilLayer`(`foil_gradient.gdshader` で縦グラデーションを**掛け算**し、親のmodulateによるフェード・光を残す)が描く)を `ResourceLoader.exists()` で分岐(`preload` だと無い時点でコンパイルが通らない)。背景も同様
- `SandTransition`:タイトル→ホーム専用。`Main` が1個生成して最前面へ置き `cover()` / `reveal()` を await。砂面は折れ線 + 頂点カラーのグラデーション(段ごとの単色だと縞に見える)。**アンカーは `anchor_right` / `anchor_bottom` へ直接代入**(11章)。砂の間は `mouse_filter = STOP`
- `Main._show_only()`:クロスフェード(`modulate:a` の Tween、実行中の Tween は kill してから作り直す、遷移中は透明な `ColorRect` で入力を塞ぐ)。タイトル→ホームだけ `_on_title_start_requested()` が「ロゴの演出 → `cover()` → `warm_up()` の完了を待つ → `_show_only()` → `reveal()`」。`.tscn` を持たない画面の多くは、初めて触れたときに作る(`Main` のプロパティの getter が `_add_screen()` で生成・接続し、隠して止めたまま待機の帯の直前へ差し込んで `_screens` へ加える。引き渡しのコマで全画面の `_ready()` が走ると1コマが約1.5秒止まるため)。作ったかどうかを見るとき(戻り先との比較・対局後の片付け)は裏の変数(`_card_room_screen` など)を読む。ランクマッチの専用画面は待機の帯・待っている間のCPU戦とつながるため `_ready()` で作る。隠した画面は `process_mode` を `DISABLED` にして丸ごと止め(`_set_screen_running()`。見えない画面の `_process`・Tween・入力を回さないため)、`HttpJson` の通信だけは `ALWAYS` で最後まで進める
- BGMの切り替えも `_show_only()` から1箇所で(`_track_for()`。9章)

## 4.0.7 ホーム画面

- **1画面に収め、タブを持たない**(GameDesign.md 9章)。上段 = 左「ミッション」/ 中央「対戦する」/ 右「ソロモード」、下段 = デッキ編集・図鑑・ショップ。
  「ミッション」は `HomeScreen` が `Layout/ContentArea` へ置き、「対戦する」「ソロモード」は `BattleTab`(`.tscn`)、下段は `DeckTab`(`.tscn`)が描く。
  **`.tscn` を持つ2つはクラス名を変えない**(`home_screen.tscn` が instance しているため。画面に出る名前との食い違いは許容)
- **札の位置とヘッダーの端・背丈は `HomeLayout`(static)1か所で決める**(`battle_rect` / `mission_rect` / `solo_rect` / `collect_rect` / `status_rect` / `header_margin` / `header_height`。どれも縦横を引数で受ける)。別々に持つと幅や端が食い違う
- `BattleTab` の `.tscn` の縦並び(`Margin/VBox`)は使わず、`StatusLabel` だけを引き取る(`_take_over_status_label()`)。`DeckTab` も `.tscn` の `Center` を捨て、ボタンを `HomeTile` へ差し替えて直下へ置く(`_to_tile()`)。`.tscn` は書き換えない
- **入口は `HomeTile`**(`Button` 継承。見出し・副題・紋章の透かしを自前で描く。`text` へは入れない)。**紋章の透かしは `CodedButtonStyle.inner_rect()` の中へ収め、比率で決めたうえで上限で止める**。`primary`(塗りつぶした真鍮)を持つ。未受取の赤い丸は札が描かず、中身の部品(`MissionEntryInfo` など)が `UiKit.badge()` で打つ。
  `prop`(`HomeProps.Kind`)を与えると紋章の代わりに小物の絵を描き、横長の札は絵を左・文字を右、そうでなければ絵を上・文字を下に中央揃えで置く(下段の3つ)
- **小物の絵は `HomeProps`(static)**: カード3枚・革装の本・宝箱・贈り物の箱。`DESIGN_SIZE` の座標で描き、`draw()` が `draw_set_transform()` で置き場所の大きさへ縮尺を掛ける。後光の `glow()` は「対戦する」の砂時計の絵と遠征の地図でも使う。
  ホバーの動きは `draw()` の `hover`(浮きの進み 0〜1。開いたまま保つ形)と `play`(入った瞬間に1度だけ流す 0〜1)で受け、`HomeTile` が両方を持つ(ミッションの箱は札の子の `MissionEntryInfo` が親の値を読む)
- 札の中身はどれも札の子でマウスを通し、札いっぱいにアンカーで追わせる。彫り文字と凹んだ枠は `EntryTilePaint`(static)
  - 「対戦する」は札を持たず、`BattleTab` が `battle_rect` の中へ上から `HomeHourglassStand`(台座の砂時計。`state_falling.png` に首から落ちる粒を重ね、押すと `rotation` を半回転。`set_card()` でその日のスポットライトの絵へ差し替え、既定はサンド)と、その下の「今日のカード」の1行(`HomeLayout.spotlight_line_rect()`。押すと `spotlight_requested(card)` → `Main` が `CardListScreen.show_card()`。`BattleTab.refresh()` がスポットライトの日(JSTの正午区切り)が変わったときだけ `CardSpotlight.fetch()` で読み直す)/
    `RankedEntryInfo.plate`(段位の帯)/ `HomeTile`(`primary` + `centered`。副題に待機の行)を積む。
    モーダルの「ランクマッチ」は `tall`(見出しを上に中央へ縦に積む)と横長(縦画面。右に徽章・左に文字。見出しは `HomeTile`)を切り替え、`show_well` を切る
  - 「ソロモード」= `SoloEntryInfo`。遠征の道の小さな地図(`SoloRun.route` / `chosen` から下から上へ。遠征が無いときは `SAMPLE_COUNTS` の形を沈めた色で)と、
    遠征(`SoloProgress.load_run()`)・今日の1問(`DailyPuzzle` / `PuzzleProgress`)の凹んだ枠2つ
  - 「ミッション」= `MissionEntryInfo`。`DailyMissionService.missions()` の行を `refresh_account()` のたびに `set_rows()` で受け、見出し・達成数・贈り物の箱と受け取れる数・3つの進み具合を描く。押すと `DailyMissionPanel`
- **「対戦する」「ソロモード」を押すと `HomeModePicker` を出す**(暗幕 + 見出し + 同じ大きさの `HomeTile` の横並び + 補助のボタン1つ + 「とじる」)。
  `BattleTab` が2つ(対局の種類 / ソロモード)を作り、**ヘッダーより手前に出すため `HomeScreen` が `mount_pickers()` で自分の子として預かる**。札を押すとモーダルを閉じてから札の `pressed` が届く。閉じるたびに `BattleTab.refresh()`
- **途中の対局があるときは「対戦する」そのものが復帰の入口になる**(見出しを「対局へ戻る」へ替え、押下を `_on_resume_pressed()` へ回す。モーダルは出さない)。待機人数は `RankedMatchmakingQueue.count_waiting()` をホームが見えている間だけ一定間隔で読む
- 「つぎはここ」(`NextStepMark`)は2つ持つ。ホームの札(CPU戦なら「対戦する」、遠征・リーサルパズルなら「ソロモード」)と、モーダルの札
- **ヘッダーの部品は `HomeScreen._place_header()` が並べる**: 名札・残高(`CurrencyChip.height_override`)・ルールブック(`icon_book`)・メニューを同じ背丈にし、左右の端を `HomeLayout.header_margin()` に揃える。
  アカウント帯(`.tscn` の幅460px)は右端まで伸ばしてルールブックの手前で止め、残高を右へ寄せる。ルールブックを押すと `LearnMenu`(暗幕 + 中央のパネル。誘導対局・遊び方・画面の見かた・キーワード辞書)
- `HomeSandMotes`(`HomeScrim` の直後・札の背面):舞い降りる砂粒。ホームが見えている間だけ動かす
- `HomeScrim`(`Background` の直後):上=アカウント帯 / 下=札 を別々の濃さで落とす。アカウント帯の下端に中央が濃く左右で消える真鍮の細線
- ホームの残高だけ `CurrencyChip.scale_factor` で大きくする。`CurrencyChip` は単位を小さく数値を大きく別々に描き、紋章と文字のあいだに縦の細線
- 副題は画面の外で変わるため、ホームを出すたびに `refresh()` で読み直す
- **初回起動の判定は `UiState`**(`user://ui_state.json`)

## 4.0.8 共通部品とUIクローム

- `ScreenHeader`(`scenes/screen_header.tscn`):外周余白24px・ヘッダー高88px・コンテンツ開始y=136をここで決める。タイトルの後ろに中央が濃く左右へ消える暗幕、下端に真鍮の細線
- `PressTracker`:押下→離した位置が要素内かで確定/取消(`CardView` / `ClickArea` が共用)
- `EmptyState`:空の一覧・待機の見せ方(印・見出し・1行)を1箇所へ
- `CodedButton`:ボタン生成の集約(画面ごとに `theme_override` を並べない)
  - 真鍮の面(`filled`)のボタンは字の縁取りを外す(暗い字と暗い縁取りが重なって潰れるため)
- `NumberPad`(`GridContainer`):数字だけの欄へ添える3×4の数字パッド(GameDesign.md 9章)。押した数字を対象の `LineEdit` へ足して `text_changed` を流す(欄の絞り込みをキーボード入力と同じ経路で通す)。キーは `FOCUS_NONE`(欄のフォーカスを奪わない)。「決定」は `with_confirm` のときだけ置き `confirmed` を流す
- `resources/theme/content_panel.tres`:一覧・詳細・モーダルの汎用パネル
- **UIクロームはコード描画、4層に分ける**(GameDesign.md 9章「共通のレイアウト規約」の言語): `UiPalette`(色・文字の段・余白の刻み・動きの尺の単一情報源)/ `ShapePaint`(面・線を三角形の primitive で描く。縦グラデーションは `gradient_convex()` が頂点と色の節のyで帯に刻む。頂点色だけでは途中の節が消えるため)/ `UiKit`(static。**面の素材と部品**: `glass()` / `well()` / `brass()` / `sand_bar()` / `paper()` / `gem()` / `seal()` / `round_face()` / `badge()` / `tag()` / `shadow()` / `hairline()` / `rule()`。**第1引数は `ci: RID`**。`StyleBox._draw()` からは `CanvasItem.draw_*` を呼べないため)/ 各 `StyleBox` 派生と `Control._draw()` 側。`UiPaint` は点列(角丸・五角形・円)と紋章を持つ
  - **枠線の太さ・角の丸み・影は `UiKit.line_w(rect)` / `UiKit.radius(rect)` が短辺から決める。**部品の側で太さの定数を持たない
  - **細い線は「芯 = 太さ − ぼかし1px」で引く**(`UiKit.stroke()`)。`ShapePaint` は芯の両側へ1pxのぼかしを足すため、太さをそのまま渡すと細い線が倍近い太さに見える
  - **意味を持たない小物の装飾(四隅のネジ・渦巻き)は付けない**。機能を示す形と紋章は積極的に付ける
  - **グループの個性は「外形」と「紋章」と「役割(主・副・取り返せない)」だけ。素材は全グループ共通**
- `CodedButtonStyle`(`extends StyleBox`):`State`(NORMAL/HOVER/PRESSED/DISABLED。`Variant` は組み込み型と衝突する)/ `Shape`(ROUNDED_RECT/CIRCLE/PILL/CHEVRON_LEFT)/ `Emblem` / `EmblemPlacement`。**面は役割で決まる**: `filled` = 真鍮の面(主)/ 既定 = 硝子の面(副)/ `danger` = 硝子に赤い縁。押せない状態は面を変えず、字と縁だけを沈める。高さ `UiKit.PILL_MAX_HEIGHT` 以下の ROUNDED_RECT は両端を丸める。**乗る・押すの動きは `hover_amount` / `press_amount`(0〜1)で描き分け、`ButtonFeel` がボタンごとの複製へ尺(`UiPalette.DUR_HOVER` / `DUR_PRESS`)でトゥイーンする**(StyleBox の状態の差し替えだけでは一瞬で切り替わり、尺を持てないため)。`.tres` の1行目は `[gd_resource type="StyleBox" script_class="CodedButtonStyle" format=3]`
- `ButtonFeel`(`scripts/ui/button_feel.gd`, static):`CodedButton.apply_styles()` が呼ぶ。ボタンへ自分専用の `CodedButtonStyle` を1つ持たせ(normal/hover/pressed の3状態に同じものを当てる)、`mouse_entered` / `mouse_exited` / `button_down` / `button_up` で量を動かす。無効の見た目は共有の `.tres` のまま
- `CodedPanelStyle`:`surface`(GLASS = 硝子の面 / WELL = 彫り込み)で面を選ぶ。入力欄(`coded_line_edit_*.tres`)は WELL、`content_panel.tres` は GLASS。`highlighted` は縁を照りの色へ、`dimmed` は沈める

| グループ | Shape | Emblem | 使う場所 |
|---|---|---|---|
| `back_nav` | CHEVRON_LEFT | NONE | 共通ヘッダーの戻る |
| `wide_text` | ROUNDED_RECT | NONE | 既定の横長ボタン |
| `icon_square` | ROUNDED_RECT | NONE | 小さな正方形(字を載せるもの) |
| `primary_action` | ROUNDED_RECT | NONE | 真鍮の面(`filled`)。画面の主の操作 |
| `danger_text` | ROUNDED_RECT | NONE | 硝子に赤い縁(`danger`)。削除・投了など取り返せない操作 |
| `icon_menu` | CIRCLE | MENU(CENTER) | ホームのハンバーガー |
| `icon_book` | CIRCLE | BOOK(CENTER。`rulebook.png`) | ホームのルールブック(遊び方の入口) |
| `icon_discord` | CIRCLE | DISCORD(CENTER) | 設定メニューのDiscord導線 |
| `icon_x` | CIRCLE | X(CENTER) | 設定メニューのX導線 |
| `icon_youtube` | CIRCLE | YOUTUBE(CENTER) | 設定メニューのYouTube導線 |

  - **`.tres` を増やすときは、それを読む `CodedButton` のグループ定数を必ず同時に足す**(読まれない `.tres` は使っているか判定できなくなる)
  - `UiPaint.Emblem.HOURGLASS` は多角形ではなく取り込みアイコン(`assets/ui/icons/hourglass.png`)を `UiPaint.draw_icon()` で描く(タイトル・通貨・行動の列・空の案内などすべてがこの1か所を通る)。反転権のボタンも同じ `draw_icon()` を使う
  - `UiPaint.Emblem` に未使用の紋章(`SWAP_ARROWS` / `BENCH` / `CHECK` / `ADVANCE` / `AWAKEN` / `HEAL` / `STRIKE`)が残るが、**enumの並びは `.tres` が整数で保存する保存データ**のため消さない(11章)
  - `EmblemPlacement.CENTER` の紋章は単位座標 ±0.55 程度に留める(±0.85 まで描くと額縁へ載り上がる)
  - 既存の `.tscn` が参照する `resources/theme/buttons/img_{グループ}_{state}.tres` はパスを維持したまま中身だけコードStyleBoxへ差し替えてある
- **見出しの書体は `UiFonts.display_font(fallback)`**(Zen Old Mincho のサブセット、約100KB)。タイトルロゴ・共通ヘッダー・`HomeFrame`・`primary` の `HomeTile` にだけ当てる。**返すフォントへ `fallbacks` を設定する**ため、サブセットに無い文字は静かに本文用へ戻る(豆腐にならない)。サブセットの更新手順は `assets/fonts/LICENSE_ZenOldMincho.txt` 末尾
- **背景イラストを持たない画面は `ScreenBackdrop`**(場所の壁の上へ夜の藍の幕を掛ける。上下が濃く中ほどが薄い縦のグラデーション + グレイン + 左右の落ち込み)。`Room`(無地 / 書庫 / 記録室 / 控えの間 / 帳場)を1行入れるだけ。部品は `RoomPaint`(static、第1引数 `CanvasItem`)。`WorkshopBackdrop` も同じ部品から組む。場所ごとの違いは壁の色味と造作だけ
- **UIに出す記号は共通フォントが字形を持つものだけ**。使える: `● ○ ◆ ■ ▲ ▼ → ← ↑ ↓ ★ ※ ×(U+00D7) −(U+2212) ＋`。使えない: `▸ ▶ ▷ ► ◀ ✓ ✔ ✕ ▪ ⌛`。エディタ実行では代替されて気づけないため、**`python tools/check_font_glyphs.py` を記号を足したら回す**
- **共通テーマはボタン3px・ラベル2pxの暗い縁取りを掛けている**。明るい面(紙)へ置く `Control` には `outline_size` を0にする(テーマ側の既定は変えない)
- **画像アセットを使う場合は原寸のアスペクト比を保った倍率だけで大きさを決め、`StyleBoxTexture` の `texture_margin_*`(9-slice)は使わない**(角だけ元ピクセルのまま残り縁が太くなる)。コード描画のStyleBoxにはこの制約は無い
