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
## ドラッグで掴んだとき。場の駒なら攻撃の対象選択に入る(GameDesign.md 9章)。
signal drag_started(view: CardView)
## ドラッグを放した/取り消した(GameDesign.md 9章「対局画面の手触り」)。
## `_notification(NOTIFICATION_DRAG_END)` から出す。
signal drag_ended(view: CardView)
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
## 動けない・動き終えた駒の色。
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
## 砂術を掴んだときに運ぶ模様の大きさ(札の中の模様に対する比)。
const SPELL_DRAG_RATIO := 0.6

## 手札のカードは小さく効果の文が読めないため、カーソルを乗せている間だけ拡大する
## (GameDesign.md 9章)。位置ではなく scale だけを動かし、下端中央を軸に上へ伸ばす。
## 持ち上げる位置は手札の並び(`CardMatchHandLayout`)が持つ。ここで位置を動かすと取り合いになる。
## 乗せたときはわずかに行き過ぎてから収まり、外したときは素直に戻す。
const HAND_HOVER_SCALE := 1.22
const HAND_HOVER_DURATION := 0.16
const HAND_UNHOVER_DURATION := 0.1
## タッチで押している間、手札の札を手札の上へ大きく浮かせる(GameDesign.md 9章「タッチでの操作」)。
const HAND_TOUCH_SCALE := 1.5

var mode: int = Mode.BOARD
## 表示するカード。手札はこれだけ、盤面は unit も併せて持つ。
var card: CardData
var unit: CardInstance
## 出せる/選べる状態か。false なら暗く表示する。
var enabled := true
## 選択中(札の枠・足元の輪を強調する)。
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
## 攻撃ドラッグの元の駒。ドラッグの間は絵を指に付けず、元の駒がその場で構える。
var drag_source := false:
	set(value):
		drag_source = value
		_pose.request()
## このターンに行動を終えている(彩度を落とす)。
var exhausted := false
## まだ攻撃できる自分の駒(GameDesign.md 9章)。攻撃済みを彩度で落とすだけでは
## その逆が示せず、6枠が並ぶと押し忘れるため、控えめな印を出す。
var ready_mark := false
## 奪った駒の足元に立てる旗の色(元の持ち主の側の色。GameDesign.md 9章)。透明なら出さない。
var seized_band := Color.TRANSPARENT
## 2段の対象選択の1段目で選んだ相手の駒(GameDesign.md 9章)。砂色の輪と「1」の札を付ける。
var pinned := false
## 足元に出す封じの印(`CardSealEffects.Mark`。GameDesign.md 9章)。NONE なら出さない。
var lock_mark := CardSealEffects.Mark.NONE
## 山札の一番上から並べた札(シビル。GameDesign.md 9章)。手札の右端に琥珀色の縁を付ける。
var deck_top := false
## 右上へ出す小さな添え字(デッキ編集の「2/2」など)。空なら出さない。
var badge := ""
## 手札でホバーしたときに拡大するか。対局画面の手札だけが true。
var hover_zoom := false
## 乗せると膨らむ倍率(膨らませるのが札の外側の画面のとき)。0なら膨らまない。
var swell := 0.0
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
## 駒の下の名前・キーワードの文字の倍率(縦画面。GameDesign.md 9章)。
var label_scale := 1.0:
	set(value):
		label_scale = value
		queue_redraw()
## 名前・キーワードに使える幅(枠の中の寸法)。隣の駒の名前に触れない広さ。
var label_room := BOARD_SIZE_PX.x:
	set(value):
		label_room = value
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
var _zoom_tween: Tween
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
	card = p_card
	enabled = p_enabled
	custom_minimum_size = HAND_SIZE_PX
	_redraw_if_changed()


func clear() -> void:
	stats.clear()
	card = null
	unit = null
	_gone = null
	motion.stop()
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
	if what == NOTIFICATION_RESIZED:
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
	# 砂術は器を持たないため、札の模様を運ぶ。
	if mode == Mode.HAND and card.is_spell:
		var side := Vector2.ONE * HAND_ART_SIDE * SPELL_DRAG_RATIO
		var palette := SandPalette.of(HourglassForms.sand_color(card.art_key()))
		preview.setup(card.emblem, side, palette.accent)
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
					stats.health,
					stats.attack,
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
	if mode == Mode.BOARD:
		_draw_board_unit()
	elif card == null:
		_draw_empty()
	else:
		HandCardPaint.draw(self)


func tint() -> Color:
	return SPENT_TINT if not enabled or exhausted else Color.WHITE


# --- 場の砂時計(枠なし) -----------------------------------------------


## 場の駒。くぼみ・輪・器・数字は子が描き、ここは名前とキーワードだけを描く。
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
	if unit != null:
		return unit.has_keyword(keyword)
	return card != null and card.has_keyword(keyword)


## 器の絵を、**元の縦横比のまま**枠へ収める(枠は正方形だが絵は縦長)。
## 足元をそろえるため、枠の下端で揃えて横は中央へ置く。
func _fit_art(texture: Texture2D, box: Rect2) -> Rect2:
	if texture == null:
		return box
	var art := texture.get_size() * (box.size.y / texture.get_size().y)
	var at := box.position + Vector2((box.size.x - art.x) * 0.5, box.size.y - art.y)
	return Rect2(at, art)


## この札で長さ `length` のものが、画面で何画素になるか。乗せて膨らむ札は膨らみきった大きさで答える
## (膨らむ途中で細かさの段をまたぐと、絵を焼き直すあいだ面が消えるため)。
func shown_pixels(length: float) -> float:
	var largest := HAND_HOVER_SCALE if hover_zoom else swell
	if largest <= 0.0:
		return length * get_global_transform().get_scale().x * screen_scale()
	var outside := get_parent() as CanvasItem
	var around := outside.get_global_transform().get_scale().x if outside != null else 1.0
	return length * around * base_scale * largest * screen_scale()


## 基準解像度の1が、画面で何画素か。
static func screen_scale() -> float:
	return (Engine.get_main_loop() as SceneTree).root.get_final_transform().get_scale().x


static func board_art_pixels() -> float:
	return BOARD_ART_SIDE * screen_scale()


static func hand_pixels() -> float:
	return HAND_SIZE_PX.x * HAND_HOVER_SCALE * screen_scale()


## 器の1枚絵。演出の写し(溜めの影など)に使う。
func _icon() -> Texture2D:
	return _art(HourglassArt.State.UPRIGHT)


func _art(state: int) -> Texture2D:
	return _art_of(card, state)


func _art_of(of: CardData, state: int) -> Texture2D:
	return HourglassArt.texture(of.art_key(), state) if of != null else null


## 場の器を収める枠。器の足が `FOOT_Y` に来る。
func board_art_box() -> Rect2:
	var above := BOARD_ART_SIDE * HourglassForms.FOOT_Y / HourglassForms.BOX.y
	return Rect2(
		Vector2((size.x - BOARD_ART_SIDE) * 0.5, FOOT_Y - above),
		Vector2(BOARD_ART_SIDE, BOARD_ART_SIDE)
	)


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
