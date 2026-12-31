# 4.0 対局画面

子がすべてコード描画の `Control` で Inspector から編集する値を持たないため、`.tscn` を作らず
`CardMatchScreen` の中で組み立てる。**画面本体(`card_match_screen.gd`)と `CardView` は1000行の上限に
届かないよう、機能は `_screen` / `_view` 参照を持つ `RefCounted` か static の描画ヘルパへ切り出す**(11章)。

## クラス一覧

| クラス | 責務 |
|---|---|
| `CardMatchScreen` | 全体を並べ `MatchState` と同期し、操作を受ける。**自分の1手は必ず `_perform()` を通す**(適用と送信を1箇所に集め、送信し忘れる経路を作らない)。`_finish_action()` が演出の状態を見て `refresh()` の時機を決めるため、**`_perform()` の呼び出し元で `refresh()` を重ねて呼ばない** |
| `CardMatchBuild` | 画面の子を生成する。`CardMatchTouch` / `CardMatchHand` / `CardMatchCpu` / `CardMatchPointer` は `_build()` より先に生成する(組み立て中に駒・タイマー・結果パネルのシグナルへ接続されるため) |
| `CardMatchGeometry` | 座標系の問い合わせ(`hp_bar_center()` / `slot_center()` / `playable_hand_rects()` / `end_turn_button_rect()`)。`CardMatchScreen` の座標定数を読むだけ |
| `CardView` / `CardViewPaint` / `HandCardPaint` | 駒・札1枚の表示。`Mode.HAND`(枠あり・コスト左上/攻撃力左下/体力右下)と `Mode.BOARD`(枠なし・台座の上の砂時計・攻撃力左下/体力右下)。**砂術は `Mode.HAND` の中の分岐**(`is_spell` で器の代わりに砂の模様・攻撃力と体力のバッジなし。`Mode.SPELL` は作らない——場での見た目が存在せず、`BOARD` との組み合わせという有り得ない状態を表現できてしまう)。守護の輪は `guard_frame`(場だけ true)。状態(`health_punch`/`attack_punch`/`unselect_amount`/`counter_offset`/`spark_amount`/strikeの offset・angle・flash)は `CardView` が持ち、描画は `CardViewPaint`(台座・紋章の印・バッジ・予測)と `HandCardPaint`(手札の面)が担う。いずれも第1引数に `CardView` を取る |
| `CardViewPose` | 場の駒の拡縮。倍率は `target_factor()` が1つに決める(押下0.97 > 身構え0.92 > 選択・ホバー・ドラッグ元1.06)。1本の Tween で動かし、倍率の入力が変わるたびフレームの終わりに1度だけ評価する。支点は台座の中心を軸にしたのと同じ見た目になるよう `pivot_offset` を逆算する(盤の配置は駒の中心軸の縮尺 `base_scale` を前提にしているため `position` は触らない)。攻撃の演出中は動かさない。`CardView.operable`(自分の手番の自分の駒)のときだけホバー・押下・選択で動く |
| `CardViewText` | 駒・札の名前とキーワードの行の描画。幅に収まるまで字を縮める(`centered()`)。場の一言は1行に入らなければ2段に折り、読める大きさ(`NOTE_LEAST`)で入らなければ、入るところまで書いて「…」で終える。手札の文字(`HandCardPaint`)も `centered()` を使う |
| `CardViewStrike` / `CardUnitFx` / `CardViewStats` | 攻撃の段取り / 場の駒の動き(砂から立つ `play_land()`・傷つく `play_shatter()`・落ちる `play_drop()`・戻る `play_raise()`・砕ける・反転・反撃。`CardView.motion` が持つ)/ 駒に見せる姿の控え(状態は手を打った瞬間に最後まで解決するため、当たるまで前の値を見せる。**場の駒の描画は `CardView.unit` ではなく、最後に合わせたときの写し `CardView.shown` を読む**。合わせるのは盤面の描き直し `take()`・当たった瞬間 `catch_up()`・反転が回りきったとき `release()` の3つだけ。`catch_up()` が動かすのは体力と攻撃力で、キーワードの印と一言は `take()` を通る描き直しだけが替える) |
| `CardArtLayer` / `CardViewFeet` | 場の駒の背面に敷く層。くぼみと輪 → 器(`HourglassVessel`。10.19節)→ 裾へ吹き寄せた砂 の順で `show_behind_parent` で並べる。演出で動くのは器の層だけにして、名前と輪を毎コマ描き直さない |
| `CardUnitFx` | `CardView` の子として重ねる演出のうち盤面の状態を参照しないもの(着地 / 崩落 / 毒砂の溶解 `play_melt()` / 硝子の閃光 / `play_recall()`)。崩落は `CardData` を受け取り絵と矩形をその時点で控える(次の同期で `card` が null になるため) |
| `CardDragArrow` | 攻撃・対象選びの、駒や札から指先への矢印。狙える相手の上では太くなり先端が駒へ吸い付く。成立せず放したときだけ0.1秒で落とす |
| `CardMatchHand` / `MatchSurface` / `CardMatchGesture` / `CardMatchPull` / `CardMatchReader` / `CardMatchForecast` | 手札の札・指の受け口・指の動きの読み取り・駒を引く操作・読む札・予測(10.25節) |
| `PlaymatLibrary` / `SandMat` | マットの定義 / 描画(10.7.1節)。**対局とショップの見本で同じ描画関数を通す**。既定は `NONE_ID`(何も敷かない) |
| `CardMatchStage` / `MatchRail` / `MatchTurnEnd` / `MatchClockMark` / `MatchFlipMark` / `MatchCoinMark` | 砂丘2面と演出の道具(`SandStage`)を作り、手番の側を明るくする / 砂丘の境の手番の板と、その上のターン終了・持ち時間・反転権の粒・コイン(10.10.0節) |
| `MatchInfoBand` / `MatchBandPlan` / `MatchHpMark` / `MatchManaMark` | 片方の情報帯(名札・体力の溝・マナの粒・枚数を、枠なしで空と砂へ直に置く)/ その座標 / 体力 / マナ。`hp_bar_rect()` 等の座標の問い合わせ、`drop_handler`(HPへのドロップ。`targetable` のときだけ受ける)、`show_emote()` を持つ |
| `CardMatchSelection` | いま選んでいるもの(手札 / 自分の枠 / TARGETING / FLIP_RIGHT / TURN_END / 未選択)と `hover_target`(`NO_HOVER` / `FACE` / 相手の枠) |
| `CardMatchPointer` | 右クリック / Esc での選択の取り消し(`cancel_selection()`)と Space = ターン終了。右クリックと Space は `CardMatchScreen._input()` から、Escはモーダルの「閉じる」を先に通すため `_unhandled_input()` から、何もない所の押下は駒や札やボタンに受け止められなかったものだけが届く `_gui_input()` から受ける。Spaceは対局中は必ず使い切る(フォーカスを持ったボタン=最後に押した投了などへ届かせないため)。相手の体力の溝を狙っているかの切り替え(`set_hover_target()`)もここが持つ |
| `CardMatchTouch` | 枠・駒・相手の体力を押して決める分岐と、攻撃の適用。引いて決める操作(`CardMatchGesture` / `CardMatchPull`)も最後はここを通す。適用は `MatchState`、段取りは `CardMatchSpell` / `CardMatchEffectTarget` / `CardMatchFlipRight` へ渡す |
| `SpellForecast` | 砂術を撃った後の予測。対局の写し(`fork()`。`MatchState` は公開メソッドの上限のためここに置く。ノードなので使い終わりに `free()` し、効果の表どうしの持ち合いは `CardEffectResolver.release()` が切る。どちらかを欠くと写し1つにつき約16KBが残る)へ実際に撃って、体力が変わる駒を返す。カードごとの計算を持たない。使う札がランダム(`random_target`)なら空を返す。予測の写しは `MatchState.random_withheld` を立て、巻き込まれた駒のランダムな効果は候補が1体のときだけ解決する(乱数の状態まで写しているため、そのまま解くと本物の結果が漏れる) |
| `CardSpellReveal` | 自分のドラッグ以外で撃たれた砂術(相手・リプレイ・観戦)の札を卓の中央に大きく出す。`CardMatchEffectStrike` が `spell_cast` で出し、終わるまで紋章の発射を `_queue()` で持ち越す(終わりの `finished` で `flush()`) |
| `CardMatchTurnPick` | ターン終了を押した後の対象選択。`press_end()` が選ぶ駒を左から順に聞き、そろったら `MatchAction.end_turn(side, picks)` を出す。前のターンに選んだ相手は駒(`CardInstance`)の組で覚え、対局が変われば忘れる |
| `CardMatchSpell` / `CardMatchEffectTarget` / `CardMatchFlipRight` | 砂術(離して撃つ `release()` / 対象へ撃つ `cast_at()`)/ 設置効果の対象選択 / 反転権 の段取り。反転権のボタンは再生・観戦の「戻る」と同じ位置(両者は同時に見えない)。反転権は `_build()` の中で重ね物(マリガンの暗幕など)より先に作る(後から足すと暗幕より手前に描かれる) |
| `CardMatchTargets` | 置ける枠・殴れる相手の強調、相打ちの予測(`refresh_own_preview()`)、反転・ターン終了の予測(4.0.2節)、身構え(`CardView.brace`) |
| `CardMatchOpening` | 対局の始まりの場面(10.10.4節)。`play(own, foe, then)` で見せ、終わりか `stop()` で片付ける。画面の入口は `CardMatchScreen.open_match(then)` |
| `CardMatchMulligan` / `MulliganSand` / `MulliganPickMark` | マリガン画面 / 札の段ごとに敷く砂の面(`raise()` 札がせり上がる・`puff()` 沈む札の砂煙)/ 引き直す札の印。選んだ枚数を `mulligan_confirmed(indices)` で返し、適用は `MatchState`。引き直す札は砂へ沈める。札の高さ(沈み・ホバーの浮き)は `MulliganSink` のばねが毎コマ決め、拡大だけを `_pose()` の tween が動かす(押し込む指に付いてくる動きと、押して沈む動きを1つの値で繋ぐため)。引いた長さと沈みの対応(半分で先へ倒れる)も `MulliganSink` が持つ。確定後は札の `mouse_filter` を IGNORE にする。`close()` は畳む演出、即時に閉じるなら `close(true)`。盤面の操作可否は `is_open()` |
| `CardMatchLog` / `CardMatchLogMoves` / `CardMatchLogBlock` / `CardMatchLogCell` | 記録と、読み返す画面 / 記録を「1ターン → 1手 → 器」へ組み直す(static。描画を持たない)/ 1ターンぶんの地層(並べる・字と矢印を書く)/ 器1つ(絵・乗る反応・押す)。長さは `CardMatchLogLook` が横と縦で1組ずつ持つ。記録は1件ごとに文・種別・側・手番の側・ターン番号・カードと、数字(HPの増減と残り・反転したあとの攻撃力と体力)を控え、**画面は文から読み取らない**。`unit_ticked` / `fatigue_damage` / 手番の終わりの `trigger_fired` のあとの記録には `ending` を付け、最後の1手から離す。地層の絵2枚(自分・相手)は `SandStrata` が1度だけ描く |
| `CardMatchTurnFeed` | 相手の1手の実況。`CardMatchLog.recorded` が渡す文をそのまま駒の近くへ出す。相手の段位と主なテーマは `FoeStanding`(`scripts/logic/foe_standing.gd`)が作り、始まりの場面が出す |
| `CardMatchStrike` / `CardMatchShake` | 攻撃の演出の進行役(被ダメージ・音を当たる瞬間まで持ち越す)/ 盤面の揺れ |
| `CardMatchEffectStrike` / `EmblemStrikeFx` / `CardMatchArrivals` | 設置効果・トリガーの紋章の進行役 / 紋章が飛ぶ演出そのもの(独立したオーバーレイ)/ 効果がまだ届いていない枠の控え(4.0.3節) |
| `CardMatchEffects` | 攻撃以外の演出の進行役(着地 / 崩落 / 硝子の閃光 / ドローと疲労の山札 / 砂へ還す)。`MatchState` のシグナルだけを見る |
| `CardFlipBeam` | 反転の光の筋と駒の裏返り(`play_flip()`)。独立したオーバーレイ(`Control._draw()` は子より背面のため画面側で描くと卓に隠れる) |
| `CardMatchSound` | 対局中の効果音。**画面側の操作ではなく `MatchState` のシグナルだけを見て鳴らす**(自分の手・CPU・オンライン・再生のすべてが同じ経路を通る) |
| `CardMatchResult` / `CardMatchOutcome` | 結果パネル / 終局後の後始末(リプレイ保存・砂金・戦績・ミッション・記録) |
| `CardMatchFinale` | 決着の瞬間(10.10.3節)。終局の後始末は即座に済ませ、結果の場面・パズル・ソロの締めは手の演出が終わってから出す |
| `CardMatchReset` | 対局をまたいで残る表示・進行役を片付ける(`_reset_for_new_match()` の中身) |
| `CardMatchCpu` | CPU戦の進行。`start_cpu_match()` の中身(棋譜の用意・マリガン)、思考の間合い(`schedule()` / `on_turn_started()` / 同じ手番の続きの `on_actions_settled()`)、1手の適用(`take_action()`)、「もう一度」(`rematch()`)。戦略・タイマー・棋譜(`_cpu` / `_cpu_timer` / `_cpu_record`)は画面が持ったまま、他の進行役と同じく直に触る |
| `CardMatchReplay` / `CardMatchOnline` / `CardMatchPuzzle` / `CardMatchSolo` / `CardMatchTutorial` | 再生コントロール / オンラインの3入口 / パズル / ソロ / 誘導対局。いずれも `_screen` 参照の切り出し |
| `CardMatchEmote` / `EmotePopupPanel` / `EmoteBubble` | エモート(6.6節) |
| `CardMatchAlert` / `CardMatchDamageAssist` / `CardMatchActionHistory` | 残り15秒の焦燥演出 / 打点アシスト / 直前の手の列 |
| `CardEffectPreview` / `CardEffectPlan` | 能力の実演(4.0.4節) |
| `CardPileViewer` | 砕けた砂・相手の手札・山札の上の札を並べる窓と、そこから1枚を選ぶ窓(10.26節) |

## 4.0.1 寸法と描画

- 座標は `CardMatchLayout` が横・縦の2組で持ち、`CardMatchArrange` が置く(4.7節)。`CardMatchGeometry` は置かれた部品から読むだけ
- **手札は `CardView.HAND_SIZE_PX`(118x158)を基準に、各部を比(`_hand_scale()`)で決める**(固定値だと辞書のように小さく置いたとき名前がはみ出す)
- **相手の列は0.92倍**(`CardMatchLayout.FOE_ROW_SCALE` を `CardView.base_scale` に掛ける)。`pivot_offset` を中心に置き `position`/`size` は変えないため、座標の問い合わせ・ドラッグの当たり判定は等倍のまま扱える
- **「反転」ボタンは選んだ駒のすぐ下**(`_flip_button_position()`、高さ `FLIP_BUTTON_SIZE`)。上へ出すと相手の駒へ重なる
- 総手数は `MatchState.turn_count` をそのまま使う(UI側で数えるとCPU同士・再生で0になる)
- **ログは結果パネルより後に `add_child()`**(終局後も上から開けるように)。エモートのUIはさらに後なので終局後は隠す

## 4.0.2 操作

- **読む**: 手札は触れた札が育ち、駒は脇に札が立つ(10.25節)
- **攻撃の予測**は `MatchState.combat_preview()`(盤面を変えずに計算。判定の順序は `_resolve_unit_combat()` と同じ:硝子→毒砂)が返し、`CardView.preview_health` へ出す。攻撃側は狙える相手が複数だと定まらないため**最も自分が削られる組**を出し、指している相手(`hover_target`)がある間だけその1組に置き換える。切り替えは相手の駒の `hovered`/`mouse_exited` と情報帯の `mouse_entered`/`mouse_exited` から。Godotはドラッグ中も enter/exit を出すため経路を分けない
- **反転・ターン終了の予測**は `TurnForecast.flip()`(反転後と、この手番の終わりの値)/ `doomed_slots()`(砂の落下で割れる枠)が返す(`MatchState` は公開関数の上限に達しているため静的クラスに分けた)。どちらも `CardInstance.ticked()`(静止・`sand_drop_count` を反映し、値を書き換えない)で数え、`tick()` も同じ関数を通す。**落砂の効果は含めない**。表示は「反転」ボタン・「ターン終了」ボタンの `mouse_entered`/`mouse_exited` から `CardMatchTargets.show_flip_forecast()` / `show_turn_end_forecast()` / `clear_forecast()` を呼び、`CardView.flip_preview`(バッジ下の札。`CardViewPaint.flip_preview()`)と `crack_preview`(ひび。`CardViewPaint.crack()`)+ 既存の「破壊」の予測へ出す。離れたら攻撃側の予測を `refresh_own_preview()` で組み直す(ひびの「破壊」が上書きしているため)
- **引く・運ぶ**: Godot のドラッグ&ドロップは使わず、`MatchSurface` が受けた押下から `CardMatchGesture` が読み取る(離す前に何が起こるかを毎コマ見せ、途中で行き先を変えられるようにするため)
- **タッチのゆらぎ吸収**: 押してから離すまでの動きが `CardMatchGesture.TAP_SLACK` 以内なら押しただけとみなす
- **設置効果の対象選択**は `CardMatchSelection.TARGETING`。枠まで決めた時点で止め、相手の駒を押すと `play_card()` の `target` へ渡す。相手の場が空ならそのまま出す。案内は行動の列へ出す(盤面へ重ねると対象の駒を隠す)
- **2段の対象選択**(GameDesign.md 9章): もう1体も選ぶ札かは `CardMatchEffectTarget.needs_second_pick(card)`(移す先を取る汲砂の刻の効果・戦わせる効果・同士討ち)、選べる駒は `second_candidates()`(設置する枠を除く)が決める。1段目で相手を選ぶと `CardMatchSelection` が相手の枠を控えて2段目(`TARGETING_ALLY`)へ進み、味方を押すと手の `target` に `CardDuelEffects.OWN_SLOT_KEY` を足して `play_card()` / `cast_at()` へ渡す。候補が1体なら2段目を飛ばしてその枠を載せ、0体なら載せない。2段目で他を押す・右クリックは1段目へ戻す。
  表示は `CardView.pinned`(台座の層に金の輪 + 左上の「1」の札)・2段目の味方の上でだけ引く砂粒の弧(盤面の手前の重ね物)・`CardMatchStatus` の案内の段ごとの文言(文は `CardMatchTargets.prompt()` が選択から決める)。
  **同士討ちは2段目も相手の駒**(`CardMatchEffectTarget.picks_foe_pair()`)。1段目が攻撃する駒、2段目が攻撃される駒で、手の `target` は `slot` に攻撃される駒、`CardTurncoatEffects.ATTACKER_KEY` に攻撃する駒を載せる
  (`slot` を攻撃される駒のままにするのは、攻撃する駒の指定が無い棋譜もそのまま再生できるため)。2段の選択から `target` を組むのは `CardMatchEffectTarget.pair_target()` だけが行う
- **ターン終了の前の対象選択**は `CardMatchSelection.TURN_END`(`slot` が聞いている駒)。印は `CardView.pinned`(札の字は `pin_tag`。ここでは出さない)と、選んである駒への砂粒の弧
- **対局の入口**: `MatchFlow`(4.0.6節)が選んでいるデッキでそのまま始める。持っていないカードの入ったデッキのときだけ、`DeckFlow.ready_then()` が始める処理を `Callable` として控え、デッキ選択画面(`CardDeckListScreen` の PICK)で選ばれたら `CardDeckSave.set_selected_index()` を書いてから呼ぶ。CPU戦は `start_cpu_match()` → `CardMatchCpu` が `Timer`(`CPU_THINK_SECONDS`)→ `CardCpuStrategy.choose_action()` を1手ずつ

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
- **届くまで前の姿で置く枠は `CardMatchArrivals` が持つ**(`CardMatchEffectStrike.arrivals`)。`effect_struck` は状態を変える直前に出るため、
  演出を組んだ時点で狙う枠と出どころの駒の枠を番号付きで控え(`hold()`)、`CardMatchScreen._refresh_row()` は控えのある枠を `show_unit()` しない(`keeps()`)。
  届いた瞬間(`hit`、紋章は `impact`)に `land()` がその枠だけを合わせ、組んだときに空いていた枠の駒は `play_land()` で立たせる。同じ枠を後の演出も狙うなら、印はそちらまで待つ。
  控えは演出が全部終わったとき(`_on_finished()`)と対局の開始(`watch()`)で空になるので、盤面が止まったままにはならない
- `EmblemStrikeFx.impact` で演出をまとめて出し、`finished` で `_screen.on_strike_finished()`(`refresh()` を含む)。`_finish_action()` は `_strike.play()` に加えて `_effect_strike.busy()` も見る

**カードの演出(GameDesign.md 9章)**

カードごとの演出は**データではなくコード**で持つ(動きがカードごとに違い、値の組み合わせでは表せないため)。

| 置き場所 | 役目 |
|---|---|
| `scripts/ui/signature/moves/{id}_entrance.gd` / `{id}_effect.gd` | 1枚ぶんの演出。`SandPlay` を継ぎ、着弾(登場では落ちきる瞬間)`hit`・全体の尺 `total` と、`open()` に像と砂の動きを書く(10.10.4節)。重く落ちる登場は `heavy_land()` を、専用の音は `sound()` を上書きする。1枚が型の違う効果を2つ持つとき(砂葬の破壊とドロー・キーの反転と総量+3)は、呼ばれた型 `style` を見て描き分ける。相手の駒の数で量が決まる効果(リリーフ)は、出どころから見た相手の駒の中心 `foes` を使う(`CardMatchEffectStrike._play_signature()` が詰める) |
| `SignatureLibrary`(`signature_library.gd`) | カード id → 演出の表。`ENTRANCES`(場に出たとき)と `EFFECTS`(紋章が飛ぶ場面の代わり)。**カードに演出を付けるときはファイルを1つ置いてここへ1行足すだけ** |
| `SignatureFxPlayer`(`signature_fx_player.gd`) | 再生役のオーバーレイ。時間 `t` を通常の尺の秒で進め、`hit(index)` / `impact` / `finished` を出す。短縮版は進みを `SHORT_RATE` 倍速くするだけで、演出側は尺の違いを知らない(砂粒だけは自分の時計で動くため、`SandMove` へ割合を渡して合わせる) |
| `SandMove`(`sand_move.gd`)/ `SandBrush` / `SandPlay` | 砂粒と器の動きだけで組む演出の土台(10.10.4節)。`open()` で部品を作り、`pose(t)` で動かす |

- **詠砂の刻の演出の入力**: 墓地の砂術の枚数は `SignatureMove.grave_spells`(`_play_signature()` が出どころの側の墓地から詰める。グリモアが文字の数に使う。上限6は演出側)。写し詠みは撃ち直す砂術があるときだけ `RECAST_SPELL` の解決の入口で静止(PULSE)の `effect_struck` を出し、不発なら出さない。アーカイブは墓地から戻す効果が `effect_drawn` を出すため `play_drawn()` 経由で、自分のHPの器へは飛ばさず駒の上だけで終える。セージの登場音は `sig_sage`、グリモアの効果音は `sig_grimoire`
- **効果**: `CardMatchEffectStrike.on_effect_struck*()` が `SignatureLibrary.effect()` を引き、あれば紋章の代わりに再生する。対象がプレイヤーなら HPの器の中心を狙う(`slot` が -1。`_on_signature_hit()` は駒の砂を散らさない)。armed・持ち越し・`_on_impact()` は紋章と共通。順に届いた対象は `_on_signature_hit()` がその駒の砂の飛散・落砂・数字だけを先に出し、揺れ・破壊・効果音は `impact` でまとめて出す。盤面を揺らすかどうかは紋章と同じく型(`style`)が決める
- **1枚が同じ対象へ同じ型の効果を続けて起こしたら1回にまとめる**(`_merges_into_open_job()`)。同じカード・同じ型・同じ対象で、同じフレームに組んだ演出がまだ開いていれば新しく組まない。後の効果の結果は `_gen_for()` がその演出の番号を付け、着弾でまとめて出す
- **演出の最中に起きた演出は後ろへ並べる**(`_signature_queue`)。効果の解決は同期的に入れ子になるため、砂塵嵐のダメージがアンヴィルの被弾を起こすと、砂塵嵐の再生中にアンヴィルの演出が届く。1つずつ番号(`gen`)を振り、持ち越した被ダメージ・砂の移動には **その枠を狙うまだ終わっていない演出のうち最も新しいものの番号**(`_gen_for()`)を付けて、その演出の着弾で出す(`_on_impact(upto)`)。「最新の番号」で付けると、砂塵嵐がアンヴィルの後ろの駒へ与えたダメージまでアンヴィルの着弾へずれる。型は再生する演出ごとに持ち(`job["style"]`)、着弾の瞬間に戻す
- **反転(SPIN)させる駒も被ダメージと同じく持ち越す**(`_spins`)。効果の反転は `unit_flipped` を出さないため、ここで `CardView.play_flip()` を呼ぶ。紋章なら `_gen_for()`、カードの演出ならその演出の番号を付け、順に届く演出(大合唱)は届いた駒から、それ以外は着弾でまとめて返す。反転が反転を呼ぶ連鎖(リバーブ・カノン)でも、返す駒がそれぞれの演出の着弾へ付く
- **登場**: `CardMatchEffects._on_unit_played()` が `SignatureLibrary.entrance()` を引き、あれば `CardView.play_land(heavy_land(), rate)` と再生を同時に始める。`impact`(落ちきった瞬間)で銘板を光らせ、`heavy_land()` なら卓を最大で揺らす。重なっても切れないよう再生役は1回ごとに作って捨てる
- **短縮版**: 一度出したカード id を `_seen`(効果)/ `_seen_entrances`(登場)に控え、`watch()`(対局の開始)で空にする
- **専用の音**は `tools/sfx_signatures.py` の `sig_*` で合成し、打点の秒を演出と揃える(9章)。登場では、駒が立ち上がって据わる音の上に重なる。効果では、砂が飛ぶ音の代わりに鳴る。短縮版では専用の音を鳴らさない(`SignatureFxPlayer.voices()`)
- 規則(実在するカード・1.2秒以内・効果の専用音はコスト6以上)は `emblem_fx_tests.gd` が見張る

## 4.0.4 能力の実演

- 置くのは図鑑・語の窓・辞書だけ。図鑑と窓は枠 `DemoFrame` に入れて使う(10.27節)
- **実演(`CardEffectPreview`)は本物の `CardMatchScreen` を `SubViewport` の中で動かし、`CardMatchLayout` の `table_rect` と両者の情報帯を囲む矩形だけを `TextureRect` へ映す**(`size_2d_override` で切り抜き、描く解像度は枠の大きさに合わせる)。対局は `silent`(BGMを切り替えず効果音を鳴らさない。固有演出の音も `SignatureFxPlayer` が親の `silent` を見て止める)・`_interactive = false`・CPUなしで、リーサルパズルと同じく `_reset_for_new_match()` → `_begin_state()` で段ごとに作り直す。勝敗・戦績・ミッションへは何も書かない
- 台本は `CardEffectPlan`(static)。`kinds(card)` が段の並び(キーワード → 効果のトリガー)を、`stage(state, side, card, kind)` が局面の差し替えと指す手(`MatchAction`)の配列を返す。対象は `CardCpuStrategy._effect_target()`、コンボ系は条件どおりの駒を置く。**全カードの台本が合法手であることを `card_effect_plan_tests.gd` が見張る**
- **きっかけは `TRIGGER_KINDS`、場や手札にあるあいだ働く能力は `PASSIVE_KINDS`(`CardData` の項目名)で段へ引く。**相手や味方の動きで働くものは `ALLY_ENTER` / `FOE_ENTER` / `FOE_SPELL` / `FOE_RAISED`(相手の番の手は `end_turn` のあとに指す)、山札の一番上を使うものは `DECK_TOP`。局面は `_place_condition_match()` が条件(`ConditionScope`)から、`_stage_effect_type()` が効果の種類から整え、「できるようになる」効果は `_use_gained()` が続きの手を足す
- **`card_effect_plan_tests.gd` は、能力を1つ抜いた札で同じ手を指し、盤面と情報帯に出るものが変わらなければ落とす**(台本に無いきっかけ・空振りする局面を、カードを足した時点で見つけるため)。禁じる効果と守護は、抜いても同じ手になるため除く
- 段の間は攻撃・紋章の演出と、出した札が場に着くまで(`strike_busy()` / `effects.placing()`)を待つ。**カードを差し替えたら世代を進め、古い台本は待ち明けに抜ける**(攻撃の途中で局面を作り直すと駒のワンショット接続が残り、二重接続のエラーになる)。隠れている間は描画も局面も止める。1周ごとに `cycle_finished`(GIFの撮影が使う)

## 4.0.5 デッキ編集・デッキ一覧

- `CardDeckEditorScreen`(`SandScreen`)は、奥の層(`middle`)に `CardWall`(全カードの一覧)と `DeckPlank`(板)、手前(`face`)に `DeckBed`(入れたカード)と字の入口を置く。一覧の下端は板に、板の下端は手前の砂に隠れる。編成中のデッキは画面が `_deck` の配列で持ち、変えるたびに3つへ渡す(部品は自分では持たない)
- **`CardWall` は見えている段の `CardTile` だけを作って使い回す**(254枚を全部置くと、部品と絵の控えが端末の記憶を使い切るため)。面の絵は直近 `KEEP` 枚ぶんだけ控え、古いものから `CardFaceArt.release()` で手放す。`release()` はほかで使っている絵を残すので、**札を描く部品は絵(`Texture2D`)を自分の変数にも持つ**。見える範囲の前後に先に作っておく段は、`_skip_unseen()` が描画だけを止める(枠で切られて見えない札にも、見えている札と同じ描画の回数がかかるため)
- `CardTile` の面・字・印は手札と同じ `CardFaceArt.picture()` + `CardFaceInk.paint()`。`name_only` は一言を外して名前を大きくする(縦の一覧)。乗る・押す・首を振るは位置と大きさだけで動かし、描き直さない。`CardSpread` は押せない `CardTile` を敷くだけの並び(「30枚を見る」)
- `DeckBed` は種類ごとに `DeckPiece` を1つ持ち、`show_deck(deck, moving, coming)` で差分だけを足し引きする。`coming`(飛んでくるカード)は場所だけ空けて待ち、`VesselFlight` が着いたら `land()` で立つ。`seat_rect()` は滑っている途中でも着く先を返す
- **一覧の札と砂丘の器を運ぶ動きは `DeckCarry` が持つ**(Godotのドラッグ&ドロップは使わない。運ぶ姿を途中で替え、離した所から飛ばすため)。`CardTile` / `DeckPiece` の `_get_drag_data()` は `lifted` を出して null を返し、以後の動きは `_input()` で受ける(引き抜いた器は、運んでいる間に片づくことがあるため)。姿は `HandCard` の `melt` で札 ⇄ 器。砂丘へ入ると `entered`、出ると `exited`、砂丘で離すと `dropped(card, from)` を出し、デッキの中身は画面が変える。運んでいる札は `touched` を立て、一覧が送られても使い回さない
- **引き抜いた器は、運んでいるあいだ `_deck` から外しておく**(`DeckBed.hold_out()` が場所だけを残す)。以後は一覧の札を運ぶときと同じ流れになり、砂丘で離すか途中でやめると `put_back` で `_deck` へ戻り、一覧の側で離すと `taken`
- 札を読むのは、対局の外の画面で共通の `CardReader`(`show_card(card, body)` / `leave()`)
- 絞り込みと検索は `CardDeckFilter`(窓を兼ねる)が `matches(card)` として合成し、画面は `changed` を受けて並べ直す。テーマの条件は `theme_matches(card, theme)`(空=指定なし / `THEME_BASE` / `CardSetLibrary` のid)で、チップは `theme_groups()`(`ShopCatalog.pack_ids()` の弾ごとのテーマ)から作る
- ショップの一覧(`CardShopScreen` の中央)は品のタイル(硝子)を場所の壁の上へ直に並べ、パネルの面を持たない(面の中へ面を入れないため)。選んだ品の枠は水色の線
- 保存は30枚ちょうどのときだけ。編集画面は必ず一覧から `open(index)`(-1は新規)
- **テーマ既定の見た目も硝子の言語**(`main_theme.tres`。素の `Button` は `img_wide_text_*`、`Panel` / `PanelContainer` は `content_panel.tres`、字は全状態でオフホワイト。素の部品が出ても古い見た目にならないため。TabBar / TabContainer は除く)
- デッキ一覧・対局前の選択は `CardDeckListScreen` 1つが `Mode`(MANAGE / PICK)で兼ねる(4.5節)

## 4.0.6 シーン構成

```
Boot                         # 起動シーン。タイトルだけを出し、残りを裏で読んでから Main へ引き渡す
Main
├── TitleScreen              # Boot から adopt_title() で受け取る
├── HomeScreen               # 1画面(上段=ミッション・対戦する・ソロモード / 下段=そろえる)
├── AccountScreen            # 初めて触れたときに作る(砂の画面の多くが同じ)
├── CardMatchScreen          # 対局・再生(コードで組み立てる)
├── CardDeckListScreen / CardDeckEditorScreen / CardListScreen
├── RuleScreen / KeywordDictScreen / ScreenGuideScreen
├── GateScreen / WeeklyBossScreen / CardRoomScreen / CardRankedMatchScreen
└── CardShopScreen / CardStatsScreen / CardRankScreen …
```

v1.0(位相制)の画面・クラス・`data/hourglasses/*.tres` は削除済み。

- `Boot`(`scenes/boot.tscn`、起動シーン):`TitleScreen` だけを出し、`scripts/boot/script_load_order.gd` の順に1フレーム12msずつスクリプトを `load()` し、続けて `CardLibrary.load_step()` でカード全種の定義を同じ予算で読んでから `main.tscn` を生成し、`Main.adopt_title()` でタイトルを渡す(Godot は class_name を参照するたびに参照先を解析するため、一度に読むと何も映らないまま十秒近く止まる)。読み終える前に押された開始・アカウントは預かり、`show_loading()` で進み具合を出して、引き渡した後 `warm_up()` を待ってからシグナルを出し直す。`Main.warm_up()` は対局画面まわりのコンパイル(下記)と生成・場の砂時計のガラスのコンパイル(10.19節)・ホームの初回描画(不透明なタイトルの裏で数コマ見せる)・デッキ編集と砂時計一覧の生成と2回の描画(作る・開く・描くを別のコマに分ける。初めて開いたコマで札の飾りと文字を一度に描いて止まるため。2回描くのは `ShapeCache` が2回目に形を控えるため。10.10節。読む札の大きさの字も、デッキ編集が見えない1枚を足してここで描いておく(`_rehearse_reading()`。1枚目だけ字の形を起こすのに長く止まるため))を済ませ、押した後の演出や画面を開く瞬間が止まらないようにする。`Boot` は `Main` の型を書かない(書くとその時点で全画面がコンパイルされる)
- `warmed` を出した後、`Main._lay_ahead()` が使うデッキの器の絵・選ぶ画面2つ・デッキ一覧・関門の器の絵・関門の画面も、この順に同じやり方で組んで描いておく(初めて開いたコマで組むと、遅い端末で0.15〜0.4秒止まるため)。**これは待たせない**: タイトルを押されるかアカウントへ移ったら(`_on_title()`)残りはやめ、いつもどおり開いたときに組む。裏で組んだだけの画面が、後で本当に開いたときの動きを変えないこと: デッキ一覧は並べるだけの `lay_out()` を使い(届いたデッキの知らせは1度しか出ないため)、関門は1度画面に出るまで、開くたびにいまの進み具合から始める
- **`Backstage.draw()` は、描いているあいだだけ画面を `Main` のいちばん奥の子へ移す。**後から作った画面はタイトルより手前に並ぶので、そのままではタイトルの上に数コマ映り、そのあいだの1押しも奪うため
- `script_load_order.gd` は生成物(`tools/gen_script_load_order.gd`。`main.tscn` から辿れるスクリプトを参照される側から順に `PATHS` へ、`CardMatchScreen` からだけ辿れるものを `MATCH_PATHS` へ並べる)。`check.sh` が毎回作り直す。漏れがあっても `main.tscn` を読むときにまとめてコンパイルされるだけで壊れない
- **`CardMatchScreen` は裏読み込みに入れない。**部品を含めて約200本あり、起動の前に読むとタイトルを待たせるため。`Main` は型を書かずパスで読み(`_match_screen()`、初めて要るときに生成する)、`Boot` の引き渡し直後に `Main.warm_up()` が `MATCH_PATHS` を1コマ12msずつ読んでから作る(読む・裏で描く道具は `Backstage`、順番は `Main` が持つ)。**部品は `CardMatchScreen` を型で持たない**(`var _screen: Control` で受け、メンバはそのまま `_screen.state` のように引く。値を受けるローカルは `var state: MatchState = _screen.state` と型を書く)。部品が親を型で持つと部品と互いを参照する輪になり、どれか1本を読むと輪ごと1コマでコンパイルされる(デスクトップのヘッドレスで約2秒)。生成器は `CardMatchScreen` が輪に入っていたら失敗で終わる。**起動経路のスクリプトに `CardMatchScreen` の型を書かない**(書くと対局画面が裏読み込みへ戻る。生成器が失敗で終わり `check.sh` が落ちる)。能力の実演(`CardEffectPreview`)も対局画面をパスで読み、見えている間に初めて実演するときに作る(詳細パネル・キーワード辞書を組み立てた時点で作ると、`warm_up()` が分けて読む前に1コマでまとめてコンパイルされる)
- 引き渡しから `warm_up()` の完了までの1コマの停止は `tools/boot_stall_probe.gd` で測る。どれも1つの単位で、長いのはデッキ編集の初回の描画と対局画面まわりの1本のコンパイル(`SignatureLibrary` など。デスクトップのヘッドレスで約0.6〜0.7秒)。引き渡しのコマはホーム・アカウント・ランクマッチの組み立てで約0.4秒
- 裏読み込みの1本の最長(デスクトップのヘッドレスで約0.4秒)はアカウント同期の15本の輪(`AccountService`・`AccountSyncService`・`NetSession` と、保存のたびに同期を呼ぶ `CardDeckSave` などの保存先)。次いで `CardView` と部品の10本の輪、輪でない `main.gd` 単体(約0.25秒)。残る輪はどれも切り出した部品が親を型で持つ形で、切っても最長は `main.gd` の水準までしか縮まないため切らない
- `Main` を単体で生成したとき(テスト)は自分で `TitleScreen` を作る
- `TitleScreen`(`.tscn` は根とスクリプトだけ。中身はコードで組む): `SandScreen` を継ぎ、今日の砂時計・砂に埋もれた題字・開始の文言・「アカウント」を持って `start_requested` を出す。色は `SpotlightMemory.recall()` で前に読めた日のものを先に使う(通信を待たずに出すため)。押されると `play_launch()`(砂時計が半回転し、文言が消える)
- `Main._show_only()`: 前も次も `SandScreen` なら `hand_over()`(地形が動いてつながる。10.24節)、片方でもそうでなければクロスフェード(`modulate:a` の Tween、実行中の Tween は kill してから作り直す、遷移中は透明な `ColorRect` で入力を塞ぐ)。タイトルの開始は `_on_title_start_requested()` が「`warm_up()` の完了を待つ(文言を「読み込み中」にする)→ `play_launch()` → `_show_only()`」。`.tscn` を持たない画面の多くは、初めて触れたときに作る(`Main` のプロパティの getter が `_add_screen()` で生成・接続し、隠して止めたまま待機の帯の直前へ差し込んで `_screens` へ加える。引き渡しのコマで全画面の `_ready()` が走ると1コマが約1.5秒止まるため)。作ったかどうかを見るとき(戻り先との比較・対局後の片付け)は裏の変数(`_card_room_screen` など)を読む。ランクマッチの専用画面は待機の帯・待っている間のCPU戦とつながるため `_ready()` で作る。隠した画面は `process_mode` を `DISABLED` にして丸ごと止め(`_set_screen_running()`。見えない画面の `_process`・Tween・入力を回さないため)、`HttpJson` の通信だけは `ALWAYS` で最後まで進める
- **入口の画面(ホームと、選ぶ画面2つ)は `Main._hub` に控え、そこから入った先の「戻る」は `_show_hub_back()` で最後に出した入口へ帰す**
- **対局の出入りは `MatchFlow`(`scripts/ui/match_flow.gd`、`Main.match_flow`)が持つ**(`Main` の行数の上限のため)。入る処理(CPU戦・ランクマッチ・ルームマッチ・パズル・誘導対局・復帰・待っている間のCPU戦)は、どれも帰す画面を渡して `enter(from)` を呼び、対局画面の「戻る」は `return_screen` へ帰す
  - CPU戦とルームマッチは `_hub`。ランクマッチは、ほかの画面を見ている間に見つかったらその画面、待機画面にいたら `_hub`。関門と今週の主は `SoloFlow` が渡す
  - 結果の「デッキを替える」(`deck_pressed`)は、始めたときに控えた `_again` を `DeckFlow.pick_for()` へ渡す(CPU戦は同じ設定でもう1局、ランクマッチは待機へ)
- **前に出していた画面へ帰すときは `Main.show_again(screen)` を通す。**使うデッキ・持っているカード・進み具合は離れているあいだに変わるため、画面ごとの読み直しをここへ集める
- 行き来は `tools/tests/match_path_smoke.gd`(`Main` を丸ごと起こす)が見る。ランクマッチは本物の列へ並ぶため入らない
- BGMの切り替えも `_show_only()` から1箇所で(`_track_for()`。9章)

## 4.0.7 ホーム画面・選ぶ画面

- **1画面に収め、タブを持たない**(GameDesign.md 9章)。`HomeScreen` は `SandScreen`(10.24節)を継ぎ、部品をコードで組む。`.tscn` は根とスクリプトだけ(`main.tscn` が instance しているため残す)
- **位置と字の大きさは `HomeLayout`(`scripts/ui/home/home_layout.gd`)1か所で決める**(`of(portrait)` が横・縦の値の組を返す)。別々に持つと列の端が食い違う
- 奥から順に、空 → `middle`(`SkyMotes`・`HomePlank`・`TodayGlass`)→ 手前の砂 → `face`(字と入口)。板の下端は手前の砂に埋まる

| 部品(`scripts/ui/home/`) | 責務 |
|---|---|
| `HomeHeader` | 名札(`HomeNameplate`。縦は人の印)・残高(`SandMoney`)・お知らせ・ルールブック・メニュー(`HomeMark`) |
| `TodayGlass` / `TodayName` | 今日の砂時計(`hold(tap)` につないだ `SandTap` の上で、指に付いて回る。角度は `GlassSwing`(10.24節)。`turn_over()` は押したときの半回転。止まっている間は `_process` を切る)/ 「今日のカード {名前}」。読めない間は名前を出さない |
| `HomeMissions` / `HomeSolo` | 空の右の2列。`HomeSolo` の言葉は `SoloStatus`、関門の粒は `GateLights`(どちらも選ぶ画面と共用) |
| `HomePlank` | 板「対戦する」。途中の対局があるときは見出しを「対局へ戻る」へ替えて押すと復帰する。右に段位(`RankStanding`)。待っている人の数は子の `WaitingWatch` が、画面が見えている間だけ一定の間隔で読む |
| `SinkSlab` | 砂へ押し込める板(`HomePlank` と `ChoicePlank` の親。リーサルパズルとルームマッチの入口の板は `SinkSlab.sinking()` でそのまま使う)。押す・外へずらす・離すは `SinkTouch` が受け、沈みと傾きを板そのものの `position` と `rotation` へ掛ける(字・段位・器・「つぎはここ」を一緒に動かすため)。押しているあいだだけ押せる範囲を上下へ広げる(沈んだ板から指が外れた扱いにしないため)。傾いた縁は段に見えるので、ぼかした縁を重ねる。止まったら `_process` を切る。画面は `lay_at(場所, 倍率)` で置く。上に立つ物は `carry()` で足し、`felt` を受けて `drop_of()`(足元の沈み)と `rotation`(板の傾き)に合わせて動かす(`let_off()` で降ろす)。押していない板は `take_weight(場所)` でも沈む(重い物が着いたとき)。倍率は `HomeLayout.press_zoom()` で、選ぶ画面も同じ深さにする |
| `SinkTouch` | 押し込める面(`SinkSlab` と、板に嵌まった `SandGo`。10.24節)の押す・外へずらす・離すを受けて、`PlankPress` と `PlankSand` へ伝える。沈んだ姿は持ち主が描く。`place(場所, 深さ)` で平らなときの場所を渡し、下端が砂に届くかをここで決める |
| `PlankPress` / `PlankRider` | 板を押し込む動き(指の側の沈み・傾き・離したときの跳ね)/ 上に立つ器1つの揺れ・浮き。描かない。`shook`(沈む・跳ねる勢い)と `landed`(浮いて戻った)を受けて動かす |
| `PlankVessel` | 選ぶ画面の板の上に立つ器1つ。板の沈みと傾きは親の板から掛かるので、`PlankRider` の浮きと揺れの差だけを足す。中のガラスは `GlassSwing` で揺れる。板の子ではない器も同じ `PlankRider` で動く(ホームは `HomeScreen` が `TodayGlass` を、ルームマッチは `WaitingVessel.ride()`) |
| `PlankSand` | 板に押された砂。画面に1つ置き、板の `sand` へ渡す。両脇の盛り上がり(`SandLand.heap()`。2枚が同時に動いても合わせて盛る)と、縁から出る粒(`SandGrains`)。いちばん手前の砂より前の層(`SandView.over_sand()`)へ置く。下端が砂に埋まる板だけが盛り上げ、粒を出す(砂に届かない縦の上の段と、砂の上に置いた板は出さない) |
| `HomeProp` | 砂に半分埋もれた小物(カード / 本 / 宝箱)と、見出し・状態の1行。触れたときの動きは `_hover`(開いたまま保つ)と `_play`(1度だけ流す)で描き分ける。状態の文が変わったら光らせる。押すと `_press` で沈み、`SandFoot.grow` で足元の砂が盛り上がる。離したときの飛び出しは `_pop` と `_burst`(絵にだけ掛ける) |
| `NextMark` | 「つぎはここ」。どの入口に付けるかは `NextStep.current()`(`scripts/logic/next_step.gd`)が決める |
| `SkyMotes` | 空の砂粒。1度だけ描き、動きは頂点シェーダー(毎コマ描き直さないため) |

- **今日のカードは `HomeScreen.look_up_today()` が日の区切り(`SpotlightMemory.day_key()`、JSTの正午)を越えたときだけ `CardSpotlight.fetch()` で読む**。色を替えるのは `Main`(`day_changed`)で、対局など地形の無い画面を出している間は、次に地形の画面を出すときまで待つ
- **選ぶ画面は `ChoiceScreen`(`scripts/ui/choice_screen.gd`)を、対局の種類とソロモードの2つで使う**(同じ姿の地形 `choice`)。板は `ChoicePlank`(`SinkSlab` に、上に立つ器 `PlankVessel` と「つぎはここ」を足したもの)。手前の砂には関門の画面と同じ `DeckRow`(10.15節)を置き、器の絵はホームの `opened()` が `DeckRow.prepare()` で先に頼む(開くコマで描くと止まるため)。`Main` が初めて触れたときに作り、出すたびに `open()`(手元の値)→ `opened()`(通信)を呼ぶ。上に立つ器は形のあるカード(`HourglassForms.has_vessel()`)だけを指す
- 状態は画面の外で変わるため、ホームを出すたびに `refresh_entries()` / `refresh_account()` で読み直す
- **初回起動の判定は `UiState`**(`user://ui_state.json`)

## 4.0.8 共通部品とUIクローム

- `PressTracker`:押下→離した位置が要素内かで確定/取消(`CardView` / `ClickArea` が共用)
- `NumberPad`(`NumberPad.make(tiles, key_size, columns)`):数字の升(`CodeTiles`)へ添える数字パッド(GameDesign.md 9章)。押した数字は `CodeTiles.type()` でキーボード入力と同じ経路を通す。キーは `FOCUS_NONE`(欄のフォーカスを奪わない)
- `resources/theme/content_panel.tres`:一覧・詳細・モーダルの汎用パネル
- **UIクロームはコード描画、4層に分ける**(GameDesign.md 9章「共通のレイアウト規約」の言語): `UiPalette`(色・文字の段・余白の刻み・動きの尺の単一情報源)/ `ShapePaint`(面・線を三角形の primitive で描く。縦グラデーションは `gradient_convex()` が頂点と色の節のyで帯に刻む。頂点色だけでは途中の節が消えるため)/ `UiKit`(static。**面の素材と部品**: `glass()` / `well()` / `brass()` / `sand_bar()` / `paper()` / `gem()` / `seal()` / `round_face()` / `badge()` / `tag()` / `shadow()` / `hairline()` / `rule()`。**第1引数は `ci: RID`**。`StyleBox._draw()` からは `CanvasItem.draw_*` を呼べないため)/ 各 `StyleBox` 派生と `Control._draw()` 側。`UiPaint` は点列(角丸・五角形・円)と紋章を持つ
  - **枠線の太さ・角の丸み・影は `UiKit.line_w(rect)` / `UiKit.radius(rect)` が短辺から決める。**部品の側で太さの定数を持たない
  - **細い線は「芯 = 太さ − ぼかし1px」で引く**(`UiKit.stroke()`)。`ShapePaint` は芯の両側へ1pxのぼかしを足すため、太さをそのまま渡すと細い線が倍近い太さに見える
  - **意味を持たない小物の装飾(四隅のネジ・渦巻き)は付けない**。機能を示す形と紋章は積極的に付ける
  - **グループの個性は「外形」と「紋章」と「役割(主・副・取り返せない)」だけ。素材は全グループ共通**
- `CodedButtonStyle`(`extends StyleBox`):`State`(NORMAL/HOVER/PRESSED/DISABLED。`Variant` は組み込み型と衝突する)/ `Shape`(ROUNDED_RECT/CIRCLE/PILL/CHEVRON_LEFT)/ `Emblem` / `EmblemPlacement`。**面は役割で決まる**: `filled` = 真鍮の面(主)/ 既定 = 硝子の面(副)/ `danger` = 硝子に赤い縁。押せない状態は面を変えず、字と縁だけを沈める。高さ `UiKit.PILL_MAX_HEIGHT` 以下の ROUNDED_RECT は両端を丸める。**乗る・押すの動きは `hover_amount` / `press_amount`(0〜1)で描き分け、`ButtonFeel` がボタンごとの複製へ尺(`UiPalette.DUR_HOVER` / `DUR_PRESS`)でトゥイーンする**(StyleBox の状態の差し替えだけでは一瞬で切り替わり、尺を持てないため)。`.tres` の1行目は `[gd_resource type="StyleBox" script_class="CodedButtonStyle" format=3]`
- `ButtonFeel`(`scripts/ui/button_feel.gd`, static):`watch_tree()` が、テーマ既定の面を持つ `Button` が木に入るたびに当てる。ボタンへ自分専用の `CodedButtonStyle` を1つ持たせ(normal/hover/pressed の3状態に同じものを当てる)、`mouse_entered` / `mouse_exited` / `button_down` / `button_up` で量を動かす。無効の見た目は共有の `.tres` のまま
- `CodedPanelStyle`:`surface`(GLASS = 硝子の面 / WELL = 彫り込み)で面を選ぶ。入力欄(`coded_line_edit_*.tres`)は WELL、`content_panel.tres` は GLASS。`highlighted` は縁を照りの色へ、`dimmed` は沈める
  - `UiPaint.Emblem.HOURGLASS` は多角形ではなく取り込みアイコン(`assets/ui/icons/hourglass.png`)を `UiPaint.draw_icon()` で描く(すべてがこの1か所を通る)。反転権のボタンも同じ `draw_icon()` を使う
  - `UiPaint.Emblem` に未使用の紋章(`SWAP_ARROWS` / `BENCH` / `CHECK` / `ADVANCE` / `AWAKEN` / `HEAL` / `STRIKE`)が残るが、**enumの並びは `.tres` が整数で保存する保存データ**のため消さない(11章)
  - `EmblemPlacement.CENTER` の紋章は単位座標 ±0.55 程度に留める(±0.85 まで描くと額縁へ載り上がる)
  - `.tres` は `resources/theme/buttons/img_wide_text_{state}.tres` の4つだけ(`main_theme.tres` の素の `Button`)。砂の画面のボタンは `SandSlab` / `SandWord` / `SandTap` が自分で描く(10.24節)
- **見出しの書体は `UiFonts.display_font(fallback)`**(Zen Old Mincho のサブセット、約360KB)。タイトルロゴ・砂の画面の決まった見出し(`SandText.title()`)にだけ当てる。**返すフォントへ `fallbacks` を設定する**ため、サブセットに無い文字は静かに本文用へ戻る(豆腐にならない)。サブセットの更新手順は `assets/fonts/LICENSE_ZenOldMincho.txt` 末尾。カード・店の品・関門などの名前に無い字があると `tools/tests/heading_glyph_tests.gd` が落ちる
- **UIに出す記号は共通フォントが字形を持つものだけ**。使える: `● ○ ◆ ■ ▲ ▼ → ← ↑ ↓ ★ ※ ×(U+00D7) −(U+2212) ＋`。使えない: `▸ ▶ ▷ ► ◀ ✓ ✔ ✕ ▪ ⌛`。エディタ実行では代替されて気づけないため、**`python tools/check_font_glyphs.py` を記号を足したら回す**
- **共通テーマはボタン3px・ラベル2pxの暗い縁取りを掛けている**。明るい面(紙)へ置く `Control` には `outline_size` を0にする(テーマ側の既定は変えない)
- **画像アセットを使う場合は原寸のアスペクト比を保った倍率だけで大きさを決め、`StyleBoxTexture` の `texture_margin_*`(9-slice)は使わない**(角だけ元ピクセルのまま残り縁が太くなる)。コード描画のStyleBoxにはこの制約は無い
