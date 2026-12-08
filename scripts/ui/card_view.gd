class_name CardView
extends Control
## 砂時計1体の表示(GameDesign.md 9章「対局画面」)。
##
## **手札と場で見た目が違う**。手札はまだ手に持っている札なのでカードの枠を持つが、
## 場に出た瞬間に枠を捨て、台座の上に立つ砂時計そのものになる。砂時計はそれ自体が
## 状態を表示する器(上の砂=体力 / 下の砂=攻撃力)であり、枠へ閉じ込めると絵が小さくなって
## 砂の量という最も重要な情報チャネルが潰れるため。
##
## 数値の配置は既存のDCGの慣習に合わせる。手札=コスト左上 / 紋章の印右上 / 攻撃力左下 / 体力右下、
## 場=攻撃力左下 / 体力右下(場ではコストを出さない)。

signal pressed(view: CardView)
## マウスを乗せたとき。デッキ編集は、クリック(=編成へ加える)と切り離して
## 詳細の表示だけをホバーで切り替えるためにこれを使う。
signal hovered(view: CardView)
## ドラッグで掴んだとき。場の駒なら攻撃の対象選択に入る(GameDesign.md 9章)。
signal drag_started(view: CardView)
## ドラッグを放した/取り消した(GameDesign.md 9章「対局画面の手触り」)。
## `_notification(NOTIFICATION_DRAG_END)` から出す。
signal drag_ended(view: CardView)
## 攻撃の演出が対象へ当たった瞬間。ダメージの見せ方はここへ合わせる。
signal strike_impact
## 攻撃の演出が終わって台座へ戻りきった。
signal strike_finished

enum Mode {
	## 場に出ている砂時計。枠を持たず、台座の上に立つ物体として描く。
	BOARD,
	## 手札。カードの枠を持ち、コストと総量(=場に出たときの体力)を出す。
	HAND,
}

const BOARD_SIZE_PX := Vector2(128, 168)
const HAND_SIZE_PX := Vector2(118, 158)
const MANA_BLUE := UiPalette.COST
const ATTACK_ORANGE := UiPalette.ATTACK
const HEALTH_RED := UiPalette.HEALTH
## 選択中の枠。守護の真鍮色と取り違えないよう、別系統の色にする。
const SELECT_CYAN := UiPalette.SELECT
const SAND_AMBER := Color(0.93, 0.78, 0.42, 1.0)
## 文字を描くときに空ける左右の余白と、縮められる下限のフォントサイズ。
const TEXT_MARGIN := 5.0
const MIN_FONT_SIZE := 9
## キーワードが1行で字の下限を割るときの2段折り(段の字の大きさ・段の送りの倍率)。
const FOLD_FONT_SIZE := 10
const FOLD_LINE_PITCH := 1.15

const STAT_RADIUS := 15.0
## 取り消しの戻る動き(GameDesign.md 9章「対局画面の手触り」)。フッと消すのではなく
## 短く縮んで消える。`selected` はすぐ false へ戻るため、この値だけで描く。
const UNSELECT_DURATION := 0.1
const UNSELECT_SHRINK := 0.78
const UNSELECT_INSET := 6.0
## バッジの跳ね(GameDesign.md 9章)。体力・攻撃力が変わった瞬間、その側のバッジだけ
## 小さく跳ねる。
const STAT_PUNCH_DURATION := 0.25
const STAT_PUNCH_SCALE := 0.3
## 身構え(GameDesign.md 9章「対局画面の手触り」)。狙える相手にカーソルを乗せたら
## わずかに縮み、輪郭(既存の選択の輪郭色)がゆっくり脈打つ。
const BRACE_SCALE := 0.92
const BRACE_PULSE_SPEED := 7.0
const BRACE_PULSE_MIN := 0.6
const BRACE_PULSE_MAX := 1.0
## 乗せた1コマ目が一番明るくなるよう、脈の位相を sin の山から始める。
const BRACE_PULSE_START := PI * 0.5
## 自分の駒の拡縮(`CardViewPose`。GameDesign.md 9章)。台座の上の物体なので札のような傾きや光の筋は持たず、
## 台座から少し立ち上がり、押すと沈む。大きくなる向きは行き過ぎて収まり、小さくなる向きは素直に戻る。
const BOARD_READY_SCALE := 1.06
const BOARD_PRESS_SCALE := 0.97
const BOARD_GRAB_POP_SCALE := 1.12
const BOARD_RISE_DURATION := 0.14
const BOARD_SINK_DURATION := 0.08
## 台座のホバー光の不透明度。操作できる自分の駒だけ強める。
const HOVER_GLOW_ALPHA := 0.1
const HOVER_GLOW_ALPHA_OPERABLE := 0.22
## 攻撃の予測。体力のバッジの上へ、結果だけを小さく出す。
const PREVIEW_RADIUS := 17.0
## 予測の丸を体力バッジの上へ置く量(丸の中心からバッジの中心まで)。バッジへ食い込ませて「この体力の結果」と読ませる。
const PREVIEW_TUCK := 4.0
const PREVIEW_RISE := STAT_RADIUS + PREVIEW_RADIUS - PREVIEW_TUCK
const PREVIEW_ALIVE := Color(0.55, 0.85, 1.0)
const PREVIEW_DEAD := Color(1.0, 0.42, 0.36)
const GUARD_BORDER := 4.0
const NORMAL_BORDER := 2.0

## 場の砂時計。台座は「上面の楕円+側面の帯」を持つ高さのある真鍮の器として描く
## (GameDesign.md 9章「対局画面の再構築」)。
const PEDESTAL_CENTER_Y := 122.0
const PEDESTAL_RADIUS := Vector2(54.0, 13.0)
const PEDESTAL_HEIGHT := 9.0
const PEDESTAL_RING_WIDTH := 2.0
const PEDESTAL_SELECT_RING_WIDTH := 4.5
const BOARD_ART_SIDE := 112.0
## 出したターンの砂時計は僅かに沈んで見せる(GameDesign.md 9章)。
const SUMMONED_SINK := 3.0
## 紋章(GameDesign.md 9章)。場の駒の大きさでは絵の飾りまで読めないため、
## **どのカードかを見分けているのはこの紋章**になる。台座の正面へ真鍮のメダルとして
## 据える。駒の背後へ大きな透かしを敷く案もあったが、128x168の枠では砂時計の絵が
## ほぼ全面を占めるため、はみ出した縁だけが見えて散らかった(実際に描いて確認した)。
const EMBLEM_PLAQUE_RADIUS := 16.0
const EMBLEM_PLAQUE_SIDE := 21.0
## 反転の演出(GameDesign.md 9章)。**反転はゲームの中心となる行動であるため、
## 演出は他より作り込む。**場のカードが枠を持たない物体になったことで、
## 砂時計そのものを持ち上げて裏返す動きが素直に描ける。
const FLIP_DURATION := 0.44
const FLIP_LIFT := 28.0
## 着地の衝撃波を出し始める進捗。
const FLIP_LAND_AT := 0.82
## **半回転をわずかに行き過ぎてから戻す**(GameDesign.md 9章)。ちょうど半分で止めると
## 機械が回したように見え、手でひっくり返した手応えが出ない。1.0 を超えると
## 持ち上げ量(`sin`)が負になるため、行き過ぎと同時に着地の沈み込みも出る。
const FLIP_OVERSHOOT := 1.07
const FLIP_SETTLE := 0.12
## 数字と絵の傾きが新しい値へ入れ替わる進捗。真横を向いて絵が見えなくなる瞬間。
const FLIP_SWAP_AT := 0.5

## 手札の絵を収める正方形の一辺。札の面の作りは `HandCardPaint` が持つ。
const HAND_ART_SIDE := 92.0
## 砂術の枠の色。砂時計と変え、手札を見た時点で「置くカードではない」と分かるようにする。
const SPELL_BORDER := Color(0.58, 0.72, 0.95, 1.0)

## 攻撃の演出(GameDesign.md 9章)。「寄る → 溜める → 当てる → 戻る」の4段。
const STRIKE_APPROACH := 0.28
const STRIKE_WIND_UP := 0.14
const STRIKE_HIT := 0.1
const STRIKE_RETURN := 0.3
## 同じターンの2回目以降は尺を詰める。連撃や6枠が並ぶ中盤で1ターンが冗長になるため。
const STRIKE_QUICK_SCALE := 0.6
## 対象から見て斜め上のどこへ立つか。真上だと振り下ろす余地が無く、真横だと横殴りに見える。
const STRIKE_STANDOFF := Vector2(64.0, 40.0)
## 当てたところ。めり込ませず、触れる位置で止める。
const STRIKE_CONTACT := Vector2(26.0, 12.0)
const STRIKE_WIND_ANGLE := 0.42
const STRIKE_HIT_ANGLE := 0.3
## 寄っている間、慣性で下端が遅れて振れる量。
const STRIKE_LAG_ANGLE := 0.16
## つまむ位置。絵の上端から少し下げる。
## 貫通で対象を通り抜けて相手プレイヤーまで届く区間。
const STRIKE_PIERCE := 0.2
const STRIKE_PIVOT_Y := 8.0
## 演出中は他の枠より手前へ出す。台座や隣の駒に潜ると渡っていく様子が見えない。
const STRIKE_Z_INDEX := 20
## 相打ちの反撃(GameDesign.md 9章)。`play_shatter()` だけでは防御側が一方的に受けて
## いるようにしか見えないため、台座正面の紋章を攻撃側へ向けて短く突き出し、すぐ戻す。
## 全身が渡っていく攻撃側の演出とは別枠の、紋章だけの軽い一撃として作る。
## ドローを起こした合図の光の輪(GameDesign.md 9章)。反撃より少し長く残す
## (突き出す動きが無いぶん、輪だけで「起きたこと」を伝える必要があるため)。
const SPARK_RADIUS := 24.0
## 手札のカードは小さく効果の文が読めないため、カーソルを乗せている間だけ拡大する
## (GameDesign.md 9章)。位置ではなく scale だけを動かし、下端中央を軸に上へ伸ばす。
## 持ち上げる位置は手札の並び(`CardMatchHandLayout`)が持つ。ここで位置を動かすと取り合いになる。
## 乗せたときはわずかに行き過ぎてから収まり、外したときは素直に戻す。
const HAND_HOVER_SCALE := 1.22
const HAND_HOVER_DURATION := 0.16
const HAND_UNHOVER_DURATION := 0.1
## タッチで押している間、手札の札を手札の上へ大きく浮かせる(GameDesign.md 9章「タッチでの操作」)。
const HAND_TOUCH_SCALE := 1.5
## 駒の下の文字を大きくしたとき(`label_scale`)、倍率1増えるごとに名前・キーワードの行を下げる量。
const LABEL_NAME_DROP := 30.0
const LABEL_NOTE_DROP := 52.0

var mode: int = Mode.BOARD
## 表示するカード。手札はこれだけ、盤面は unit も併せて持つ。
var card: CardData
var unit: CardInstance
## 出せる/選べる状態か。false なら暗く表示する。
var enabled := true
## 選択中(枠・台座の輪を強調する)。
var selected := false:
	set(value):
		selected = value
		_pose.request()
		_ring.request()
## 自分の駒で、いま操作できる(自分の手番で空き枠ではない)。ホバー・押下・選択の拡縮はこのときだけ動く。
var operable := false:
	set(value):
		operable = value
		_pose.request()
## 左ボタンを押している間(確定の判定は `PressTracker` が持つ)。
var pressed_down := false:
	set(value):
		pressed_down = value
		_pose.request()
## 攻撃ドラッグの元の駒。ドラッグの間は絵を指に付けず、元の駒が台座で構える。
var drag_source := false:
	set(value):
		drag_source = value
		_pose.request()
## このターンに行動を終えている(彩度を落とす)。
var exhausted := false
## まだ攻撃できる自分の駒(GameDesign.md 9章)。攻撃済みを彩度で落とすだけでは
## その逆が示せず、6枠が並ぶと押し忘れるため、控えめな印を出す。
var ready_mark := false
## 奪った駒の台座の縁に出す帯の色(元の持ち主の側の色。GameDesign.md 9章)。透明なら出さない。
var seized_band := Color.TRANSPARENT
## 2段の対象選択の1段目で選んだ相手の駒(GameDesign.md 9章)。金の輪と「1」の札を付ける。
var pinned := false
## 台座に出す封じの印(`CardSealEffects.Mark`。GameDesign.md 9章)。NONE なら出さない。
var lock_mark := CardSealEffects.Mark.NONE
## 山札の一番上から並べた札(シビル。GameDesign.md 9章)。手札の右端に琥珀色の縁を付ける。
var deck_top := false
## 右上へ出す小さな添え字(デッキ編集の「2/2」など)。空なら出さない。
var badge := ""
## 手札でホバーしたときに拡大するか。対局画面の手札だけが true。
var hover_zoom := false
## 対局中の手札で実際に払うコスト(GameDesign.md 9章)。-1 なら札のコストのまま出す。
var play_cost := -1
## ドラッグで掴めるか(GameDesign.md 9章)。手札は空き枠へ出す、場の駒は相手を攻撃する。
var draggable := false
## ドラッグを受ける枠なら、放されたときに呼ぶ処理を持つ。空なら受けない。
var drop_handler := Callable()
## いま指先に付いているドラッグの絵。砂術の構え(`CardMatchSpellDrag`)が光らせる。
var drag_preview: CardDragPreview
## 攻撃の対象を選んでいる間だけ出す予測(GameDesign.md 9章)。
## 負のときは出さない。`preview_dead` なら破壊されることを示す。
var preview_health := -1:
	set(value):
		preview_fade.observe(preview_health, value)
		preview_health = value
var preview_dead := false
## 「反転」ボタンにカーソルがある間の予測(`TurnForecast.flip()` の戻り値)。空なら出さない。
var flip_preview: Dictionary = {}
## 「ターン終了」にカーソルがある間、砂が落ちて割れる駒へひびを出す(GameDesign.md 9章)。
var crack_preview := false
## 攻撃の演出の状態(GameDesign.md 9章)。**段取りは CardViewStrike が書き換える**ため
## 公開している。絵(`_art_layer`)だけをずらし、上端を支点に回す。
var striking := false:
	set(value):
		striking = value
		if not value:
			_pose.request()
var strike_flash := 0.0
var strike_tween: Tween
## 相打ちの反撃(GameDesign.md 9章)。紋章の描画位置へこのぶんだけ足す。
var counter_offset := Vector2.ZERO
## 効果を持つ駒が発火した合図(GameDesign.md 9章)。ドローを起こす設置効果・
## トリガーが盤面上の駒から起きたとき、紋章の周りへ短い光の輪を出す。
var spark_amount := 0.0
## 取り消しの戻る動き(GameDesign.md 9章「対局画面の手触り」)。`play_unselect()` が
## 1.0にして0へ戻す。0の間は何も描かない。
var unselect_amount := 0.0
## 選んだ輪の出(0で出始め、1で満値)と、守護の輪の明滅の係数(`CardViewRing`)。
var select_amount := 1.0
var guard_blink := 1.0
## 取り消しで予測の丸を畳む動き(`CardViewPreviewFade`)。
var preview_fade := CardViewPreviewFade.new(self)
## バッジの跳ね(GameDesign.md 9章)。体力・攻撃力のどちらが変わったかで別々に持つ
## (変わった側のバッジだけ跳ねるため)。
var health_punch := 0.0
var attack_punch := 0.0
## 場の攻撃力・体力のバッジの倍率(縦画面=1.4。Architecture.md 4.7節)。跳ねる演出はこの上に重なる。
var stat_scale := 1.0:
	set(value):
		stat_scale = value
		queue_redraw()
## 駒の下の名前・キーワードの文字の倍率(縦画面。GameDesign.md 9章)。
var label_scale := 1.0:
	set(value):
		label_scale = value
		queue_redraw()
## 反転ボタンがキーワードの行の席へ出ているあいだ、その行を描かない。
var keywords_hidden := false:
	set(value):
		if keywords_hidden != value:
			keywords_hidden = value
			queue_redraw()
## 置き場所が決める縮尺(相手の列・縦画面の駒と手札)。身構えの縮み・手札の拡大はこれに掛ける。
var base_scale := 1.0:
	set(value):
		base_scale = value
		scale = Vector2.ONE * value * _pose.factor()
		_pose.resync()
## 身構え(GameDesign.md 9章「対局画面の手触り」)。`CardMatchTargets` が、狙える
## (=`selected`)相手へカーソルが乗ったときだけ true にする。対象選択が終わったら
## (`refresh()` で光りが消えるとき)必ず false へ戻す。
var brace: bool = false:
	set(value):
		if brace == value:
			return
		brace = value
		_pose.request()
		_sync_process()
		_brace_pulse = BRACE_PULSE_START if value else 0.0
		if not value:
			queue_redraw()

var _font: Font
var _hovering := false
var _tracker := PressTracker.new()
var _sand: CardViewSandFx
## 反転の進捗(0.0〜1.0)。負のときは反転していない。
var _art_reference_cache := 0.0
var _art_reference_card: CardData
var _flip_progress := -1.0
var _flip_tween: Tween
var _zoom_tween: Tween
## 設置の着地・破壊の崩落・硝子の割れる閃光。駒の上へ重ねて描く子ノード。
var _fx: CardUnitFx
var _strike: CardViewStrike
## 場の駒の台座の面と絵。親の背面に敷き、攻撃では絵の層だけを動かす(`CardArtLayer`)。
var _pedestal: CardArtLayer
var _art_layer: CardArtLayer
var _flourish: CardViewFlourish
## バッジの跳ねの判定用。前回 `show_unit()` に渡された体力・攻撃力(GameDesign.md 9章)。
var _prev_health := -1
var _prev_attack := -1
## 反転の演出が真横を向くまで、数字と絵の傾きを `_prev_*`(直前に描いた値)のまま据え置く。
## 状態は反転の手を打った瞬間に入れ替わるが、見せるのは回り切る瞬間(`FLIP_SWAP_AT`)。
var _stats_held := false
## 身構えの脈打ち(GameDesign.md 9章)。`brace` の間だけ `_process` で進める。
var _brace_pulse := 0.0
var _pose := CardViewPose.new(self)
var _ring := CardViewRing.new(self)
var _drawn_look: Array = []
var _redraw_check_pending := false
## 場でコード描画の動く絵を出している間は true。`HourglassLive` は引かれ続けた絵だけを描くため、毎フレーム引き直す。
var _live := false


func _ready() -> void:
	_font = ThemeDB.fallback_font
	var theme_font := get_theme_default_font()
	if theme_font != null:
		_font = theme_font
	custom_minimum_size = HAND_SIZE_PX if mode == Mode.HAND else BOARD_SIZE_PX
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	_sand = CardViewSandFx.new(self)
	_pedestal = CardArtLayer.new(self, CardArtLayer.Part.PEDESTAL)
	_art_layer = CardArtLayer.new(self, CardArtLayer.Part.ART)
	add_child(_pedestal)
	add_child(_art_layer)
	_sync_layers()
	_fx = CardUnitFx.new()
	_fx.size = size
	add_child(_fx)
	# 身構えの脈打ちだけが継続的な再描画を要る(GameDesign.md 9章「対局画面の手触り」)。
	# `brace` が立つまでは `_process` を止めておく。
	set_process(false)


## 場の砂時計として表示する。**同じ駒が居続けているあいだ**、体力・攻撃力が前回から
## 変わっていればバッジを跳ねさせる(GameDesign.md 9章)。駒が入れ替わった(出た/
## 破壊された)ときは前回値が無関係になるため跳ねない。
func show_unit(p_unit: CardInstance) -> void:
	mode = Mode.BOARD
	if p_unit != unit:
		_stats_held = false
	if _stats_held:
		_redraw_if_changed()
		return
	if p_unit != null and unit == p_unit:
		if p_unit.health != _prev_health:
			_ensure_flourish()
			_flourish.punch_stat(true)
		if p_unit.attack != _prev_attack:
			_ensure_flourish()
			_flourish.punch_stat(false)
	unit = p_unit
	card = null if p_unit == null else p_unit.data
	_prev_health = -1 if p_unit == null else p_unit.health
	_prev_attack = -1 if p_unit == null else p_unit.attack
	custom_minimum_size = BOARD_SIZE_PX
	_redraw_if_changed()


## 脈打つ輪郭のための継続的な再描画と、動く絵を引き続ける処理。`brace` か `_live` の間だけ動く
## (`_sync_process()` で制御)。**動く絵は描き直さない**(絵が自分で動くため、駒ごと描き直すと重い)。
func _process(delta: float) -> void:
	if brace:
		_brace_pulse += delta * BRACE_PULSE_SPEED
		queue_redraw()
	if _live and card != null and is_visible_in_tree():
		HourglassLive.live_texture(card.art_key(), _icon_state())


func _sync_process() -> void:
	set_process(brace or _live)


## 取り消しの戻る動き(GameDesign.md 9章)。光っていた枠を短く縮めて消す。
func play_unselect() -> void:
	_ring.play_unselect()


## 狙えない相手を押したとき、守護の輪を明滅させる。
func blink_guard() -> void:
	_ring.blink_guard()


## 手札のカードとして表示する。
func show_card(p_card: CardData, p_enabled: bool) -> void:
	mode = Mode.HAND
	unit = null
	card = p_card
	enabled = p_enabled
	custom_minimum_size = HAND_SIZE_PX
	_redraw_if_changed()


## ダメージを受けた:砂が砕けて散る(消える砂と落ちる砂の描き分けは `CardViewSandFx`)。
func play_shatter(amount: int) -> void:
	_sand.play_shatter(amount)


## 相打ちの反撃:紋章が攻撃側へ向けて短く突き出し、すぐ戻る(GameDesign.md 9章)。
## `dir_x` は突き出す向き(正で右、負で左)。**段取りは `CardViewFlourish` が持つ**
## (1ファイル1000行の上限に達したため、`CardViewStrike` と同じ形で切り出した)。
func play_counter(dir_x: float) -> void:
	_ensure_flourish()
	_flourish.play_counter(dir_x)


## 効果を持つ駒が発火した:紋章の周りへ短い光の輪を出す(GameDesign.md 9章)。
## エコー・クラック・ページ・メモリーのようにドローを起こす設置効果・トリガーが、
## その駒自身から働いたことを示す軽い合図。盤面を動かさないため、揺れも移動も伴わない。
func play_spark() -> void:
	_ensure_flourish()
	_flourish.play_spark()


func _ensure_flourish() -> void:
	if _flourish == null:
		_flourish = CardViewFlourish.new(self)


## 反転の手で変わった数字を、演出が回り切るまで直前の値のまま見せる。
## 状態の変更から表示の更新までのあいだ(`show_unit()` が呼ばれる前)に呼ぶ。
func hold_stats(of: CardInstance) -> void:
	if of == null or of != unit or _prev_health < 0:
		return
	_stats_held = true


## 画面に出している攻撃力・体力。反転の演出中は据え置いた値(`hold_stats()`)。
func shown_attack() -> int:
	return _prev_attack if _stats_held else unit.attack


func shown_health() -> int:
	return _prev_health if _stats_held else unit.health


func _release_stats() -> void:
	if not _stats_held:
		return
	_stats_held = false
	if unit != null:
		show_unit(unit)
	queue_redraw()


func play_flip() -> void:
	if _flip_tween != null and _flip_tween.is_valid():
		_flip_tween.kill()
	_flip_progress = 0.0
	_flip_tween = create_tween()
	_flip_tween.tween_method(_set_flip_progress, 0.0, FLIP_OVERSHOOT, FLIP_DURATION)
	(
		_flip_tween
		. tween_method(_set_flip_progress, FLIP_OVERSHOOT, 1.0, FLIP_SETTLE)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	_flip_tween.finished.connect(_on_flip_finished)


func _set_flip_progress(value: float) -> void:
	_flip_progress = value
	if value >= FLIP_SWAP_AT:
		_release_stats()
	queue_redraw()


func _on_flip_finished() -> void:
	_flip_progress = -1.0
	_release_stats()
	queue_redraw()


## 場に出した:台座の少し上から落ちて着地する(GameDesign.md 9章)。
func play_land(heavy := false, time_rate := 1.0) -> void:
	_fx.size = size
	_fx.play_land(heavy, time_rate)


## 破壊された:砕けて台座へ崩れ落ちる。**枠が空になった後も演出だけが残る**ため、
## 絵はこの時点で渡しておく(`card` は次の同期で null になる)。
func play_break(broken: CardData) -> void:
	_fx.size = size
	var texture := _art_of(broken, HourglassArt.State.FALLEN)
	if texture == null:
		return
	_fx.play_break(texture, _fit_art(texture, board_art_box()))


## 毒砂で破壊された:割れずに溶け落ちる(GameDesign.md 9章)。
func play_melt(melted: CardData) -> void:
	_fx.size = size
	var texture := _art_of(melted, HourglassArt.State.FALLEN)
	if texture == null:
		return
	_fx.play_melt(texture, _fit_art(texture, board_art_box()))


## 硝子が最初のダメージを吸った:膜が割れる閃光を出す。
func play_glass_break() -> void:
	if card == null:
		return
	var texture := _icon()
	if texture == null:
		return
	_fx.size = size
	_fx.play_glass_break(_fit_art(texture, board_art_box()))


## ターン終了の1粒:砂が下の部屋へ流れる。
func play_drop() -> void:
	_sand.play_drop()


## 効果で砂が上へ戻る:`play_drop()` の逆向き(GameDesign.md 6章)。
func play_raise() -> void:
	_sand.play_raise()


func clear() -> void:
	_stats_held = false
	card = null
	unit = null
	_prev_health = -1
	_prev_attack = -1
	queue_redraw()


func is_empty() -> bool:
	return card == null


func _get_drag_data(_at_position: Vector2) -> Variant:
	if not draggable or card == null or not enabled:
		return null
	if mode == Mode.BOARD:
		pressed_down = false
		drag_source = true
		_pose.pop()
	else:
		set_drag_preview(_make_drag_preview())
	drag_started.emit(self)
	return {"card_view": self}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not drop_handler.is_valid() or not data is Dictionary:
		return false
	return (data as Dictionary).get("card_view") is CardView


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	drop_handler.call((data as Dictionary)["card_view"])


## ドラッグが終わった(枠に落とした/取り消した、いずれも)。攻撃ドラッグの矢印
## (`CardDragArrow`)を消す合図として使う(GameDesign.md 9章「対局画面の手触り」)。
func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _art_layer != null:
		_sync_layers()
	if what == NOTIFICATION_DRAG_END:
		if drag_source:
			drag_source = false
		drag_ended.emit(self)


## 掴んでいる間はカードの絵だけを運ぶ。**札に描かれているのと同じ大きさ・同じ縦横比**に
## する。カードの枠に合わせると絵が札の中より大きく出て、掴んだ瞬間に絵が膨らんで見える。
## 動かす方向と逆へ遅れて傾く物理は `CardDragPreview` が持つ(GameDesign.md 9章)。
func _make_drag_preview() -> Control:
	var preview := CardDragPreview.new()
	drag_preview = preview
	# 砂術は砂時計の絵を持たないため、札の窓と同じ紋章を同じ色で運ぶ。
	if mode == Mode.HAND and card.is_spell:
		var side := Vector2.ONE * HandCardPaint.SPELL_EMBLEM_SIDE
		preview.setup(card.emblem, side, SPELL_BORDER)
		return preview
	var texture := _icon() if mode == Mode.BOARD else _art(HourglassArt.State.UPRIGHT)
	var art := _fit_art(texture, _hand_art_box() if mode == Mode.HAND else board_art_box()).size
	preview.setup(texture, art)
	return preview


func _on_mouse_entered() -> void:
	_hovering = true
	_pose.request()
	if enabled:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# ホバー音(GameDesign.md 9章)。**空き枠では鳴らさない**。押しても何も
		# 起きない場所で音だけ返ると、押せるように聞こえる。
		if card != null:
			SoundBank.play(SoundBank.Sfx.HOVER)
	if not TouchInput.active:
		_zoom(true)
	hovered.emit(self)
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovering = false
	pressed_down = false
	_pose.request()
	_zoom(false)
	queue_redraw()


## 拡大中は隣の札より手前へ出す。手札は絶対座標で並べているため、
## そのままだと後から足した右隣の札に上端を隠される。
func _zoom(active: bool, zoom_scale := HAND_HOVER_SCALE) -> void:
	if not hover_zoom or mode != Mode.HAND:
		return
	pivot_offset = Vector2(size.x * 0.5, size.y)
	z_index = 1 if active else 0
	if _zoom_tween != null and _zoom_tween.is_valid():
		_zoom_tween.kill()
	_zoom_tween = create_tween()
	var target := Vector2.ONE * (zoom_scale if active else 1.0) * base_scale
	if active:
		_zoom_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_zoom_tween.tween_property(self, "scale", target, HAND_HOVER_DURATION)
	else:
		_zoom_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		_zoom_tween.tween_property(self, "scale", target, HAND_UNHOVER_DURATION)


func lift_for_touch(active: bool) -> void:
	_zoom(active, HAND_TOUCH_SCALE)


func _gui_input(event: InputEvent) -> void:
	# **場の空き枠も押せなければならない。**カードを出す先はまさに空き枠であり、
	# ここで弾くと対局開始時(場が全て空)に1枚も出せなくなる。手札の空きスロットは
	# 呼び出し側が visible = false にしているため、そもそも入力が届かない。
	if card == null and mode == Mode.HAND:
		return
	var result := _tracker.feed(event, size)
	if result == PressTracker.Result.PRESSED:
		pressed_down = true
	elif result != PressTracker.Result.NONE:
		pressed_down = false
	if result == PressTracker.Result.CONFIRMED:
		pressed.emit(self)


## 対局画面は1手ごとに全部の枠へ `show_unit()` / `show_card()` を配り直す。前回描いたときと
## 見た目を決める値が同じなら描き直さない(Web版では描き直しのたびにGLの番号を使い捨てる。
## Pitfalls.md)。呼び出し側は直後に `selected` などを代入するため、比べるのはフレームの終わり。
func _redraw_if_changed() -> void:
	if _redraw_check_pending:
		return
	_redraw_check_pending = true
	_check_redraw.call_deferred()


func _check_redraw() -> void:
	_redraw_check_pending = false
	if _look() != _drawn_look:
		queue_redraw()


## 描いた見た目を決める値。演出(攻撃・反転・跳ね・ホバー)は自分で描き直すため含めない。
func _look() -> Array:
	var look := [
		mode,
		card,
		unit,
		enabled,
		selected,
		deck_top,
		exhausted,
		ready_mark,
		seized_band,
		pinned,
		lock_mark,
		play_cost,
		badge,
		preview_health,
		preview_dead,
		flip_preview.duplicate(),
		crack_preview,
		stat_scale,
		label_scale,
		size,
		_hovering,
		TextSize.factor(),
	]
	if unit != null:
		(
			look
			. append_array(
				[
					unit.data,
					shown_health(),
					shown_attack(),
					unit.summoned_this_turn,
					unit.held_quick,
					unit.flipped_this_turn,
					unit.attacks_this_turn,
					unit.glass_intact,
					unit.granted_keywords.duplicate(),
					unit.granted_effects.size(),
					unit.silenced,
				]
			)
		)
	return look


func _draw() -> void:
	_drawn_look = _look()
	if mode != Mode.BOARD or card == null:
		_set_live(false)
	if mode == Mode.BOARD:
		_draw_board_unit()
	elif card == null:
		_draw_empty()
	else:
		HandCardPaint.draw(self)
		_sand.draw(self)
	# 台座の面と絵は背面の子が描く。親が描き直したときに合わせて描き直す。
	_pedestal.queue_redraw()
	_art_layer.queue_redraw()


func _tint() -> Color:
	if not enabled or exhausted:
		return Color(0.55, 0.55, 0.6, 1)
	return Color(1, 1, 1, 1)


# --- 場の砂時計(枠なし) -----------------------------------------------


func _draw_board_unit() -> void:
	if card == null:
		CardViewPaint.pedestal_ring(self)
		return
	var tint := _tint()
	if crack_preview:
		CardViewPaint.crack(self)
	# 輪は絵の後に描く。守護(真鍮の二重の輪)と選択中(水色の太い輪)は駒が立っていても
	# 必ず見えなければならないため、絵の下へ隠してはいけない。
	CardViewPaint.pedestal_ring(self)
	CardViewPaint.pedestal_plaque(self, tint)
	CardViewPaint.lock_mark(self, self)
	CardViewMark.tags(self)
	if ready_mark and not selected:
		CardViewPaint.pedestal_glow(self, Color(UiPalette.SAND, 0.18))
	if _hovering and enabled:
		var alpha := HOVER_GLOW_ALPHA_OPERABLE if operable else HOVER_GLOW_ALPHA
		CardViewPaint.pedestal_glow(self, Color(1, 1, 1, alpha))
	_draw_board_stats()
	_draw_board_labels(tint)


## 場に出す絵。コード描画のカードは動く絵(GameDesign.md 9章)。
func _shown(still: Texture2D) -> Texture2D:
	var live := not card.is_spell and HourglassLive.has_shader(card.art_key())
	_set_live(live)
	return HourglassLive.live_texture(card.art_key(), _icon_state()) if live else still


func _set_live(live: bool) -> void:
	if live != _live:
		_live = live
		_sync_process()


## 攻撃力=左下 / 体力=右下。台座の高さに合わせて左右へ振り分ける。**値が変わった側だけ
## バッジを跳ねさせる**(GameDesign.md 9章「対局画面の手触り」)。
func _draw_board_stats() -> void:
	if unit == null:
		return
	var y := PEDESTAL_CENTER_Y + 6.0
	var radius := STAT_RADIUS * stat_scale
	var attack_radius := radius * (1.0 + attack_punch * STAT_PUNCH_SCALE)
	var health_radius := radius * (1.0 + health_punch * STAT_PUNCH_SCALE)
	var attack_at := Vector2(radius + 2.0, y)
	var health_at := Vector2(size.x - radius - 2.0, y)
	CardViewPaint.stat(self, attack_at, shown_attack(), ATTACK_ORANGE, attack_radius)
	CardViewPaint.stat(self, health_at, shown_health(), HEALTH_RED, health_radius)
	if flip_preview.is_empty():
		CardViewPaint.preview(self, health_at)
	else:
		CardViewPaint.flip_preview(self, attack_at, health_at)


func _draw_board_labels(tint: Color) -> void:
	# 文字を大きくしたぶんは駒の下へはみ出させる(上へ寄せると攻撃力・体力のバッジに重なる)。
	var grow := label_scale - 1.0
	var name_size := roundi(14 * label_scale)
	_centered_text(card.display_name, name_size, _name_baseline(), UiPalette.IVORY * tint)
	var note := CardViewPaint.keyword_text(self)
	if not note.is_empty() and not keywords_hidden:
		_draw_note(note, size.y - 3.0 + grow * LABEL_NOTE_DROP, UiPalette.GOLD * tint)


func _name_baseline() -> float:
	return size.y - 18.0 + (label_scale - 1.0) * LABEL_NAME_DROP


## 名前の行の下端(駒ローカル)。反転ボタンがここへ食い込んで出る。
func name_row_bottom() -> float:
	return _name_baseline() + _font.get_descent(roundi(14 * label_scale))


## キーワードの行。字の下限(縦は倍率を掛ける)を割るときは、語の境目で2段に折る。
func _draw_note(note: String, baseline: float, color: Color) -> void:
	var start := roundi(12 * label_scale)
	var lowest := roundi(MIN_FONT_SIZE * label_scale)
	var words := note.split(" ")
	if words.size() < 2 or _fitted_size(note, start, lowest) > 0:
		_centered_text(note, start, baseline, color)
		return
	var half := ceili(words.size() * 0.5)
	var fold_size := roundi(FOLD_FONT_SIZE * label_scale)
	_centered_text(" ".join(words.slice(0, half)), fold_size, baseline, color)
	var pitch := fold_size * FOLD_LINE_PITCH
	_centered_text(" ".join(words.slice(half)), fold_size, baseline + pitch, color)


## 幅に収まる最大の字の大きさ。`lowest` まで下げても収まらなければ 0。
func _fitted_size(text: String, font_size: int, lowest: int) -> int:
	var limit := size.x - TEXT_MARGIN * 2.0
	while font_size >= lowest:
		if _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= limit:
			return font_size
		font_size -= 1
	return 0


# --- 手札のカード -------------------------------------------------------


## 手札の見た目は `HAND_SIZE_PX`(118x158)を基準に組んである。**キーワード辞書のように
## 小さく置く場所があるため、各部の寸法はそこからの比で決める**。固定値のままだと、
## 名前とキーワードの行が札の外へ出たり、総量のバッジの上へ乗ったりする
## (枠・輪郭の太さを大きさに合わせる `CodedButtonStyle` と同じ考え方)。
func _hand_scale() -> float:
	return minf(size.x / HAND_SIZE_PX.x, size.y / HAND_SIZE_PX.y)


## 手札の絵を収める枠。
func _hand_art_box() -> Rect2:
	var scale := _hand_scale()
	var side := HAND_ART_SIDE * scale
	return Rect2(Vector2((size.x - side) * 0.5, 9.0 * scale), Vector2(side, side))


# --- 共通 ---------------------------------------------------------------


## 守護のように**形でも示すキーワード**(GameDesign.md 9章)の問い合わせ。
## 場の駒は付与・消去を反映する。
func _has_live_keyword(keyword: int) -> bool:
	if unit != null:
		return unit.has_keyword(keyword)
	return card != null and card.has_keyword(keyword)


## 砂時計の絵を、**元の縦横比のまま**枠へ収める(枠は正方形だが絵は縦長)。
## 正方形へ引き伸ばすと砂時計が横に潰れる。倍率は3状態で共通の基準(いちばん背の高い
## 状態のキャンバス)から求めるため、状態が切り替わっても絵の大きさが跳ねない。
## 台座に立って見えるよう、枠の下端で揃えて横は中央へ置く。
func _fit_art(texture: Texture2D, box: Rect2) -> Rect2:
	var reference := _art_reference()
	if reference <= 0.0 or texture == null:
		return box
	var art := texture.get_size() * (box.size.y / reference)
	var at := box.position + Vector2((box.size.x - art.x) * 0.5, box.size.y - art.y)
	return Rect2(at, art)


## 3状態のうちいちばん高いキャンバスの高さ。カードが変わるまで変わらないため覚えておく。
func _art_reference() -> float:
	if card == null:
		return 0.0
	if _art_reference_card == card:
		return _art_reference_cache
	_art_reference_card = card
	_art_reference_cache = 0.0
	for state in HourglassArt.State.values():
		var texture := _art(state)
		if texture != null:
			_art_reference_cache = maxf(_art_reference_cache, texture.get_size().y)
	return _art_reference_cache


## 体力と攻撃力の比で3枚を切り替える(GameDesign.md 9章)。手札は常に上向き。
func _icon() -> Texture2D:
	return _art(_icon_state())


func _icon_state() -> int:
	if unit == null:
		return HourglassArt.State.UPRIGHT
	if shown_attack() > shown_health():
		return HourglassArt.State.FALLEN
	if shown_attack() >= shown_health() - 1:
		return HourglassArt.State.FALLING
	return HourglassArt.State.UPRIGHT


func _art(state: int) -> Texture2D:
	return _art_of(card, state)


func _art_of(of: CardData, state: int) -> Texture2D:
	return HourglassArt.texture(of.art_key(), state) if of != null else null


## 場の絵を収める枠。下端が台座の高さに来る正方形。
func board_art_box() -> Rect2:
	return Rect2(
		Vector2((size.x - BOARD_ART_SIDE) * 0.5, PEDESTAL_CENTER_Y + 4.0 - BOARD_ART_SIDE),
		Vector2(BOARD_ART_SIDE, BOARD_ART_SIDE)
	)


func _draw_empty() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var color := SELECT_CYAN if selected else Color(0.3, 0.28, 0.3, 0.5)
	CardViewPaint.dashed_rect(self, rect, color)


## カードの幅に収まらない文字列は、収まるまでフォントを縮めて描く。
## 語にしないキーワードは短い言い換えとはいえ語より長く、カードの幅は118pxしかないため。
func _centered_text(
	text: String, font_size: int, baseline: float, color: Color, limit_override := -1.0
) -> void:
	var limit := limit_override if limit_override > 0.0 else size.x - TEXT_MARGIN * 2.0
	var width := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while width > limit and font_size > MIN_FONT_SIZE:
		font_size -= 1
		width = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(
		_font,
		Vector2((size.x - width) * 0.5, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)


## 攻撃の演出。**段取りは CardViewStrike が持つ**(1ファイル1000行の上限に達したため、
## 「駒の見た目」と「殴りに行く段取り」で分けた)。状態はここに残し、描画も引き続き行う。
func play_strike(target_center: Vector2, quick := false, follow_center := Vector2.INF) -> void:
	if _strike == null:
		_strike = CardViewStrike.new(self)
	_strike.play(target_center, quick, follow_center)


## 攻撃の演出で絵の層を動かす。台座・輪・数字は置いていく(`CardArtLayer`)。
func set_strike_pose(offset: Vector2, angle: float) -> void:
	_art_layer.position = offset
	_art_layer.rotation = angle


func redraw_art() -> void:
	_art_layer.queue_redraw()


func _sync_layers() -> void:
	for layer in [_pedestal, _art_layer]:
		layer.size = size
	_art_layer.set_strike_pivot(Vector2(size.x * 0.5, board_art_box().position.y + STRIKE_PIVOT_Y))
