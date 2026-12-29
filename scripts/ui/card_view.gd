class_name CardView
extends Control
## 砂時計1体の表示(GameDesign.md 9章「対局画面」)。
##
## **手札と場で見た目が違う**。手札はまだ手に持っている札なのでカードの面を持つが、
## 場に出た瞬間に札はほどけ、砂の上に立つ器そのものになる。器はそれ自体が状態を表示する
## (上の砂=体力 / 下の砂=攻撃力)ため、枠へ閉じ込めない。
##
## 数値の配置は既存のDCGの慣習に合わせる。手札=コスト左上 / 紋章の印右上 / 攻撃力左下 / 体力右下、
## 場=攻撃力左下 / 体力右下(場ではコストを出さない)。

signal pressed(view: CardView)
## マウスを乗せたとき。デッキ編集は、クリック(=編成へ加える)と切り離して
## 詳細の表示だけをホバーで切り替えるためにこれを使う。
signal hovered(view: CardView)
## 攻撃の演出が対象へ当たった瞬間。ダメージの見せ方はここへ合わせる。
signal strike_impact
## 攻撃の演出が終わって、くぼみへ戻りきった。
signal strike_finished

enum Mode {
	## 場に出ている砂時計。枠を持たず、砂の上に立つ物体として描く。
	BOARD,
	## 手札。カードの枠を持ち、コストと総量(=場に出たときの体力)を出す。
	HAND,
}

const BOARD_SIZE_PX := Vector2(120, 216)
const HAND_SIZE_PX := Vector2(118, 158)
const MANA_BLUE := UiPalette.COST
const ATTACK_ORANGE := UiPalette.ATTACK
const HEALTH_RED := UiPalette.HEALTH
## 選べない札の色。
const SPENT_TINT := Color(0.62, 0.60, 0.68, 1.0)
## 選択中の枠。守護の白い輪と取り違えないよう、別系統の色にする。
const SELECT_CYAN := UiPalette.SELECT
const SAND_AMBER := Color(0.93, 0.78, 0.42, 1.0)

const STAT_RADIUS := 15.5
## 取り消しの戻る動き(GameDesign.md 9章「対局画面の手触り」)。フッと消すのではなく
## 短く縮んで消える。`selected` はすぐ false へ戻るため、この値だけで描く。
const UNSELECT_DURATION := 0.1
const UNSELECT_SHRINK := 0.78
const UNSELECT_INSET := 6.0
## 身構え(GameDesign.md 9章「対局画面の手触り」)。狙える相手にカーソルを乗せたら
## わずかに縮み、輪郭(既存の選択の輪郭色)がゆっくり脈打つ。
const BRACE_SCALE := 0.92
const BRACE_PULSE_SPEED := 7.0
const BRACE_PULSE_MIN := 0.6
const BRACE_PULSE_MAX := 1.0
## 乗せた1コマ目が一番明るくなるよう、脈の位相を sin の山から始める。
const BRACE_PULSE_START := PI * 0.5
## 自分の駒の拡縮(`CardViewPose`。GameDesign.md 9章)。砂の上の物体なので札のような傾きや光の筋は持たず、
## 少し伸び上がり、押すと沈む。大きくなる向きは行き過ぎて収まり、小さくなる向きは素直に戻る。
const BOARD_READY_SCALE := 1.06
const BOARD_PRESS_SCALE := 0.97
const BOARD_GRAB_POP_SCALE := 1.12
const BOARD_RISE_DURATION := 0.14
const BOARD_SINK_DURATION := 0.08
## 攻撃の予測。体力のバッジの上へ、結果だけを小さく出す。
const PREVIEW_RADIUS := 17.0
## 予測の丸を体力バッジの上へ置く量(丸の中心からバッジの中心まで)。バッジへ食い込ませて「この体力の結果」と読ませる。
const PREVIEW_TUCK := 4.0
const PREVIEW_RISE := STAT_RADIUS + PREVIEW_RADIUS - PREVIEW_TUCK
const PREVIEW_ALIVE := Color(0.55, 0.85, 1.0)
const PREVIEW_DEAD := Color(1.0, 0.42, 0.36)

## 場の駒の器。立っている足元の高さ・器の高さ・砂に残るくぼみの大きさ(枠の中の寸法)。
const FOOT_Y := 164.0
const BOARD_ART_SIDE := 160.0
const HOLLOW_RADIUS := Vector2(57.6, 13.6)
## 枠のいちばん上は手番の板に重なるため、押せる範囲から外す。
const BOARD_TOUCH_TOP := 28.0
## 数字を足元の中心から左右へ離す量(器の高さに対する比)。
const STAT_SPREAD := 0.33
## 数字の円を、足元の高さから円の半径の何倍だけ上げるか。
const STAT_RAISE := 0.55

## 札の中で器(砂術は模様)が占める正方形の一辺。札の面の作りは `CardFaceArt` と `HandCardPaint` が持つ。
const HAND_ART_SIDE := 104.0
## 砂術の枠の色。砂時計と変え、手札を見た時点で「置くカードではない」と分かるようにする。
const SPELL_BORDER := Color(0.58, 0.72, 0.95, 1.0)

var mode: int = Mode.BOARD
## 表示するカード。手札はこれだけ、盤面は unit も併せて持つ。
var card: CardData
var unit: CardInstance
## 場の駒の、いま見せている姿の写し。**描画は `unit` ではなくこちらを読む**(`unit` は手を打った瞬間に
## 最後まで解決した状態で、演出が届く前の描き直しで結果が先に見えてしまうため)。
var shown: CardInstance
## 出せる/選べる状態か。false なら暗く表示する。
var enabled := true
## 選択中(札の枠・足元の輪を強調する)。
var selected := false:
	set(value):
		selected = value
		_pose.request()
		_ring.request()
		_redraw_if_changed()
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
## 指が引いている駒(反転・攻撃)。その場で構える。
var held := false:
	set(value):
		held = value
		_pose.request()
## このターンに行動を終えている。器だけが少し陰る。
var exhausted := false:
	set(value):
		exhausted = value
		art_layer.rest(value, unit != null and unit == _drawn_unit)
## まだ攻撃できる自分の駒(GameDesign.md 9章)。攻撃済みを彩度で落とすだけでは
## その逆が示せず、6枠が並ぶと押し忘れるため、控えめな印を出す。
var ready_mark := false
## 奪った駒の足元に立てる旗の色(元の持ち主の側の色。GameDesign.md 9章)。透明なら出さない。
var seized_band := Color.TRANSPARENT
## 2段の対象選択の1段目で選んだ相手の駒と、ターン終了の前に対象を聞いている駒(GameDesign.md 9章)。砂色の輪を付ける。
var pinned := false
## 輪に添える丸札の字。空なら輪だけ。
var pin_tag := ""
## 足元に出す封じの印(`CardSealEffects.Mark`。GameDesign.md 9章)。NONE なら出さない。
var lock_mark := CardSealEffects.Mark.NONE
## 右上へ出す小さな添え字(デッキ編集の「2/2」など)。空なら出さない。
var badge := ""
## 乗せると膨らむ倍率(膨らませるのが札の外側の画面のとき)。0なら膨らまない。
var swell := 0.0
## 札の面の絵。出しているあいだ持ち続ける(`StillBaker.release()` に手放されないため)。
var face_picture: Texture2D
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
## 攻撃で枠を離れている最中か。段取りは `CardViewStrike` が持つ。
var striking := false:
	set(value):
		striking = value
		feet.grow(0.0 if value else float(stands()))
		queue_redraw()
		if not value:
			_pose.request()
## 取り消しの戻る動き(GameDesign.md 9章「対局画面の手触り」)。`play_unselect()` が
## 1.0にして0へ戻す。0の間は何も描かない。
var unselect_amount := 0.0
## 選んだ輪の出(0で出始め、1で満値)と、守護の輪の明滅の係数(`CardViewRing`)。
var select_amount := 1.0
var guard_blink := 1.0
## 取り消しで予測の丸を畳む動き(`CardViewPreviewFade`)。
var preview_fade := CardViewPreviewFade.new(self)
## 場の攻撃力・体力の数字の倍率(縦画面・文字の大きさ「大」。Architecture.md 4.7節)。
var stat_scale := 1.0:
	set(value):
		stat_scale = value
		queue_redraw()
## 数字を足元から左右へ離す量。縦は隣の駒と近いため、内側へ寄せる。
var stat_spread := STAT_SPREAD:
	set(value):
		stat_spread = value
		queue_redraw()
## 駒の下の名前・場の一言の文字の倍率(縦画面。GameDesign.md 9章)。
var label_scale := 1.0:
	set(value):
		label_scale = value
		queue_redraw()
## 名前の代わりに書く字(遊び方の「自分」「相手」)。空なら名前。
var caption := ""
## 名前・場の一言に使える幅(枠の中の寸法)。隣の駒の名前に触れない広さ。
var label_room := BOARD_SIZE_PX.x:
	set(value):
		label_room = value
		queue_redraw()
## 反転ボタンが場の一言の席へ出ているあいだ、その行を描かない。
var note_hidden := false:
	set(value):
		if note_hidden != value:
			note_hidden = value
			queue_redraw()
## 置き場所が決める縮尺(相手の列・縦画面の駒と手札)。身構えの縮み・手札の拡大はこれに掛ける。
var base_scale := 1.0:
	set(value):
		base_scale = value
		scale = Vector2.ONE * value * _pose.factor()
		_pose.resync()
		feet.settle()
## 身構え(GameDesign.md 9章「対局画面の手触り」)。`CardMatchTargets` が、狙える
## (=`selected`)相手へカーソルが乗ったときだけ true にする。対象選択が終わったら
## (`refresh()` で光りが消えるとき)必ず false へ戻す。
var brace: bool = false:
	set(value):
		if brace == value:
			return
		brace = value
		_pose.request()
		set_process(brace)
		_brace_pulse = BRACE_PULSE_START if value else 0.0
		feet.layer.queue_redraw()
## 立っている砂の面。足元の砂・くぼみ・名前の色を決める。
var ground: SandGround:
	set(value):
		ground = value
		queue_redraw()
		feet.settle()
## 演出が使う道具の組(`SandStage`)。対局画面の駒だけが持つ。
var stage: SandStage
## 駒の動きと、いま見せている砂の量。
var motion := CardUnitFx.new(self)
## 体力と攻撃力の見せ方と、足元(くぼみ・輪・影・吹き寄せた砂)。
var stats := CardViewStats.new(self)
var feet := CardViewFeet.new(self)
## 器の層。攻撃・被弾・反転では、この層だけが動く。
var art_layer := CardArtLayer.new(self, CardArtLayer.Part.ART)

var _font: Font
var _hovering := false
var _tracker := PressTracker.new()
var _strike: CardViewStrike
## 名前と数字の手前に重ねる印(「1」「奪」の札・封じ・予測)。
var _over: PaintedShape
## 演出が器を引き取った駒。盤面が更新されて枠が空くまで、描かない。
var _gone: CardInstance
## 前回描いた駒。
var _drawn_unit: CardInstance
## 身構えの脈打ち(GameDesign.md 9章)。`brace` の間だけ `_process` で進める。
var _brace_pulse := 0.0
var _pose := CardViewPose.new(self)
var _ring := CardViewRing.new(self)
var _drawn_look: Array = []
var _redraw_check_pending := false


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
	add_child(feet.layer)
	add_child(art_layer)
	_sync_layers()
	if mode == Mode.BOARD:
		_ensure_board()
	# 身構えの脈打ちだけが継続的な再描画を要る(GameDesign.md 9章「対局画面の手触り」)。
	# `brace` が立つまでは `_process` を止めておく。
	set_process(false)


## 場の砂時計として表示する。**同じ駒が居続けているあいだ**、体力・攻撃力が前回から
## 変わっていれば数字が跳ね、砂が新しい量へ動く(GameDesign.md 9章)。駒が入れ替わった
## (出た/破壊された)ときは前回値が無関係になるため動かさない。
func show_unit(p_unit: CardInstance) -> void:
	mode = Mode.BOARD
	_ensure_board()
	if not stats.take(p_unit):
		_redraw_if_changed()
		return
	if p_unit != _gone:
		_gone = null
	unit = p_unit
	shown = null if p_unit == null else p_unit.copy()
	card = null if p_unit == null else p_unit.data
	custom_minimum_size = BOARD_SIZE_PX
	_redraw_if_changed()


## 脈打つ輪郭のための継続的な再描画。`brace` の間だけ動く。
func _process(delta: float) -> void:
	_brace_pulse += delta * BRACE_PULSE_SPEED
	queue_redraw()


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
	shown = null
	card = p_card
	enabled = p_enabled
	custom_minimum_size = HAND_SIZE_PX
	_redraw_if_changed()


func clear() -> void:
	stats.clear()
	card = null
	unit = null
	shown = null
	_gone = null
	motion.stop()
	queue_redraw()


func is_empty() -> bool:
	return card == null


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_sync_layers()


func _on_mouse_entered() -> void:
	_hovering = true
	_pose.request()
	if enabled:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		# ホバー音(GameDesign.md 9章)。**空き枠では鳴らさない**。押しても何も
		# 起きない場所で音だけ返ると、押せるように聞こえる。
		if card != null:
			SoundBank.play(SoundBank.Sfx.HOVER)
	hovered.emit(self)
	queue_redraw()


func _on_mouse_exited() -> void:
	_hovering = false
	pressed_down = false
	_pose.request()
	queue_redraw()


## 対局の駒は自分で入力を受けないため、指が乗ったことを外から知らせる(`CardMatchGesture`)。
func hover(on: bool) -> void:
	_hovering = on
	_pose.request()
	if on and card != null:
		SoundBank.play(SoundBank.Sfx.HOVER)


func _has_point(point: Vector2) -> bool:
	var area := Rect2(Vector2.ZERO, size)
	if mode == Mode.BOARD:
		area = area.grow_side(SIDE_TOP, -BOARD_TOUCH_TOP)
	return area.has_point(point)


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
		exhausted,
		ready_mark,
		seized_band,
		pinned,
		pin_tag,
		lock_mark,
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
	if shown != null:
		(
			look
			. append_array(
				[
					shown.data,
					stats.health,
					stats.attack,
					shown.summoned_this_turn,
					shown.held_quick,
					shown.flipped_this_turn,
					shown.attacks_this_turn,
					shown.glass_intact,
					shown.granted_keywords,
					shown.granted_effects.size(),
					shown.silenced,
				]
			)
		)
	return look


func _draw() -> void:
	_drawn_look = _look()
	if mode == Mode.BOARD:
		_draw_board_unit()
	elif card == null:
		_draw_empty()
	else:
		HandCardPaint.draw(self)


func tint() -> Color:
	return Color.WHITE if enabled else SPENT_TINT


# --- 場の砂時計(枠なし) -----------------------------------------------


## 場の駒。くぼみ・輪・器・数字は子が描き、ここは名前と場の一言だけを描く。
func _draw_board_unit() -> void:
	var standing := stands()
	feet.layer.queue_redraw()
	art_layer.queue_redraw()
	_over.repaint()
	_sync_feet(standing)
	stats.tone(tint())
	if not standing or unit == null:
		_drawn_unit = null
		if not standing:
			stats.hide()
		return
	stats.place()
	stats.write(unit == _drawn_unit)
	if unit != _drawn_unit and not motion.rising() and not striking:
		stats.settle()
	_drawn_unit = unit
	if not striking:
		CardViewText.board_labels(self, tint())


## 器が立っているか。演出が引き取った後は、枠が空く前でも立っていない。
func stands() -> bool:
	return card != null and (unit == null or unit != _gone)


## 名前と一言と印の濃さ(器と足元と数字は別に動かす)。
func fade_labels(alpha: float) -> void:
	self_modulate.a = alpha
	if _over != null:
		_over.modulate.a = alpha


## 演出が器を引き取った。
func leave() -> void:
	_gone = unit
	queue_redraw()


func _sync_feet(standing: bool) -> void:
	if standing and not motion.rising() and not striking:
		feet.grow(1.0)
	elif not standing and _gone == null:
		feet.grow(0.0)


## 枠の中の位置が、画面のどこにあるか。乗せたときの拡縮は含めない。
func on_screen(local: Vector2) -> Vector2:
	var at := position + size * 0.5 + (local - size * 0.5) * base_scale
	var parent := get_parent() as CanvasItem
	return parent.get_global_transform() * at if parent != null else at


func host_scale() -> float:
	var parent := get_parent() as CanvasItem
	return parent.get_global_transform().get_scale().x if parent != null else 1.0


func _ensure_board() -> void:
	if _over != null:
		return
	feet.build()
	stats.build()
	_over = PaintedShape.new(func(shape: PaintedShape) -> void: CardViewMark.draw_over(self, shape))
	add_child(_over)


## 名前の行の下端(枠の中の高さ)。反転ボタンはこの下へ出る。
func name_row_bottom() -> float:
	return CardViewText.name_row_bottom(self)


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
	return Rect2(Vector2((size.x - side) * 0.5, 4.0 * scale), Vector2(side, side))


# --- 共通 ---------------------------------------------------------------


## 守護のように**形でも示すキーワード**(GameDesign.md 9章)の問い合わせ。
## 場の駒は付与・消去を反映する。
func _has_live_keyword(keyword: int) -> bool:
	if shown != null:
		return shown.has_keyword(keyword)
	return card != null and card.has_keyword(keyword)


## この札で長さ `length` のものが、画面で何画素になるか。乗せて膨らむ札は膨らみきった大きさで答える
## (膨らむ途中で細かさの段をまたぐと、絵を焼き直すあいだ面が消えるため)。
func shown_pixels(length: float) -> float:
	if swell <= 0.0:
		return length * get_global_transform().get_scale().x * ScreenOrientation.pixel_scale()
	var outside := get_parent() as CanvasItem
	var around := outside.get_global_transform().get_scale().x if outside != null else 1.0
	return length * around * base_scale * swell * ScreenOrientation.pixel_scale()


## 拡大して立てた駒の字を焼く細かさ。0なら画面の細かさのまま。
func sharpness() -> float:
	return base_scale * ScreenOrientation.pixel_scale() if base_scale > 1.0 else 0.0


static func board_art_pixels() -> float:
	return BOARD_ART_SIDE * ScreenOrientation.pixel_scale()


## 手札に並ぶ札の幅(画素)。
static func hand_pixels() -> float:
	return HAND_SIZE_PX.x * CardMatchLayout.current().hand_scale * ScreenOrientation.pixel_scale()


## 器の1枚絵。演出の写し(溜めの影など)に使う。
func _icon() -> Texture2D:
	return _art(HourglassArt.State.UPRIGHT)


func _art(state: int) -> Texture2D:
	return _art_of(card, state)


func _art_of(of: CardData, state: int) -> Texture2D:
	return HourglassArt.texture(of.art_key(), state) if of != null else null


func _draw_empty() -> void:
	var face := UiKit.rr(Rect2(Vector2.ZERO, size), UiKit.RADIUS_MIN)
	UiKit.stroke(get_canvas_item(), face, Color(SandPalette.today().soft, 0.35), 2.0)


## 攻撃の演出。段取りは `CardViewStrike` が持つ。`target` と `through` は画面の上の位置。
func play_strike(target: Vector2, quick := false, through := Vector2.INF) -> void:
	if _strike == null:
		_strike = CardViewStrike.new(self)
	_strike.play(target, quick, through)


func _sync_layers() -> void:
	feet.layer.fit()
	art_layer.fit()
	feet.settle()
