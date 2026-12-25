class_name CardTile
extends SandTap
## 一覧に並べる札1枚(GameDesign.md 9章「砂時計図鑑・デッキ編集」)。面は手札と同じで、右上に入れた枚数が付く。
## 乗せる(タッチは押さえる)と読む札を出す合図を出し、押すと選ぶ。
##
## 面・字・印は1度だけ描き、乗る・押す・首を振るは位置と大きさだけで動かす。

signal picked(tile: CardTile)
signal aimed(tile: CardTile)
signal left
## 運ぼうとした。`at` は指の位置(画面の上)。
signal lifted(tile: CardTile, at: Vector2)

const HOLD_SECONDS := 0.28
const RISE := 5.0
const PRESS_SHRINK := 0.04
const DIM := Color(0.40, 0.36, 0.44)
## 枚数の札の中心(札の右上の角から)と字の大きさ。後ろは名前だけの札のとき。
const COUNT_AT := Vector2(-13.0, 4.0)
const COUNT_PX := 13.0
const LONE_COUNT_AT := Vector2(-17.0, 6.0)
const LONE_COUNT_PX := 19.0
const LOCK_RADIUS := 17.0
const PUNCH := 0.32
const PUNCH_SECONDS := 0.24
const LIFTED := 1.12
## 飛び出す器の高さ(札の砂の線までの高さに対する比)。
const VESSEL_RATIO := 0.86

var card: CardData
## 札の1単位あたりの画素。
var unit := 1.0
## 面を描く細かさ(1単位あたりの画素)。0なら画面の細かさ。
var sharpness := 0.0
var count := 0
var limit := 0
## 枚数の代わりに出す字(「×2」)。
var mark := "":
	set(value):
		mark = value
		_mark.repaint()
## 持っていない。
var locked := false
## 指が置かれている(一覧が送られても、この札は使い回さない)。
var touched := false
## `Look` と面の絵は、描いているあいだ持ち続ける。
var _look: CardFaceInk.Look
var _picture: Texture2D
var _body := Node2D.new()
var _face := PaintedShape.new(_paint_face)
var _mark := PaintedShape.new(_paint_mark)
var _shake := 0.0
var _held := false
var _hold: Tween
var _shake_tween: Tween
var _punch_tween: Tween


func _init() -> void:
	super()
	add_child(_body)
	_body.add_child(_face)
	_body.add_child(_mark)
	felt.connect(_lay)
	mouse_entered.connect(_on_entered)
	mouse_exited.connect(left.emit)
	button_down.connect(_on_down)
	button_up.connect(_on_up)
	pressed.connect(_on_pressed)


## `name_only` は一言を載せず、名前を大きくする。
func show_card(p_card: CardData, p_unit: float, name_only := false) -> void:
	var same := _look != null and card == p_card and _look.name_only == name_only
	if same and is_equal_approx(unit, p_unit):
		return
	card = p_card
	unit = p_unit
	size = Vector2(CardFaceInk.WIDTH, CardFaceInk.REST_HEIGHT) * unit
	_look = CardFaceInk.Look.new(card)
	_look.name_only = name_only
	_picture = CardFaceArt.picture(card, size, pixels())
	_body.position = size * 0.5
	_face.repaint()
	_mark.repaint()
	_lay()


## 面の絵の幅の画素。
func pixels() -> float:
	return size.x * (sharpness if sharpness > 0.0 else ScreenOrientation.pixel_scale())


## 入れた枚数と上限。`bump` で枚数の印が跳ねる。
func show_count(p_count: int, p_limit: int, p_locked: bool, bump := false) -> void:
	count = p_count
	limit = p_limit
	locked = p_locked
	_face.modulate = DIM if locked or count >= limit else Color.WHITE
	_mark.repaint()
	if bump:
		punch()


## 札の中の器の範囲(画面の上)。
func vessel_rect() -> Rect2:
	var line := CardFaceInk.ground(card, 0.0) * unit
	var tall := line * VESSEL_RATIO
	var wide := tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	var foot := global_position + Vector2(size.x * 0.5, line)
	return Rect2(foot - Vector2(wide * 0.5, tall), Vector2(wide, tall))


func can_add() -> bool:
	return not locked and count < limit


## 理由を示す印(枚数・錠)を跳ねさせる。
func punch() -> void:
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_punch_tween = create_tween()
	_punch_tween.tween_method(_set_punch, 1.0, 0.0, PUNCH_SECONDS)


## 入らない札を押した返事。
func refuse() -> void:
	if _shake_tween != null and _shake_tween.is_valid():
		_shake_tween.kill()
	_shake_tween = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	for swing in RefuseShake.SWINGS:
		_shake_tween.tween_method(_set_shake, _shake, swing, RefuseShake.STEP)
	punch()


func _set_shake(value: float) -> void:
	_shake = value
	_lay()


func _set_punch(value: float) -> void:
	var spot := _mark_spot()
	_mark.scale = Vector2.ONE * (1.0 + PUNCH * value)
	_mark.position = spot * (1.0 - _mark.scale.x)


func _lay() -> void:
	_body.position = size * 0.5 + Vector2(_shake, -RISE * _hover * (1.0 - _press))
	_body.scale = Vector2.ONE * (1.0 - PRESS_SHRINK * _press)


# --- 指 -----------------------------------------------------------------


func _on_entered() -> void:
	if not TouchInput.active:
		aimed.emit(self)


func _on_down() -> void:
	_held = false
	if not TouchInput.active:
		return
	_stop_hold()
	_hold = create_tween()
	_hold.tween_interval(HOLD_SECONDS)
	_hold.tween_callback(_on_held)


func _on_held() -> void:
	_held = true
	aimed.emit(self)


func _on_up() -> void:
	_stop_hold()
	if _held:
		left.emit()


## 押さえて読んだあとに離しても、選んだことにしない。
func _on_pressed() -> void:
	if not _held:
		picked.emit(self)
	_held = false


func _stop_hold() -> void:
	if _hold != null and _hold.is_valid():
		_hold.kill()


func _notification(what: int) -> void:
	if what == NOTIFICATION_SCROLL_BEGIN:
		_stop_hold()


func _gui_input(event: InputEvent) -> void:
	var touch := event as InputEventScreenTouch
	if touch != null:
		touched = touch.pressed


## 指では縦の動きを一覧の送りに譲り、横へ動かしたときだけ持ち上がる。運ぶ動きは `DeckCarry` が持つ。
func _get_drag_data(at: Vector2) -> Variant:
	if card == null or not can_add() or TouchScroll.is_sending():
		return null
	var moved := get_local_mouse_position() - at
	if TouchScroll.is_touching() and absf(moved.y) >= absf(moved.x):
		return null
	lifted.emit(self, get_global_transform() * get_local_mouse_position())
	return null


## 持ち上げられた。離しても選んだことにせず、一覧が送られても使い回させない。
func take_up() -> void:
	_stop_hold()
	_held = true
	touched = true
	left.emit()


func let_down() -> void:
	touched = false


# --- 描画 ---------------------------------------------------------------


func _paint_face(shape: PaintedShape) -> void:
	if _look == null:
		return
	var rect := Rect2(-size * 0.5, size)
	shape.draw_texture_rect(_picture, CardFaceArt.picture_rect(rect), false)
	for part: CardFaceInk.Part in _look.parts():
		if part != CardFaceInk.Part.FULL:
			var at := rect.position + CardFaceInk.spot(part, _look, 0.0).at * unit
			CardFaceInk.paint(shape, part, _look, at, unit)


## 印の中心(札の中心から)。
func _mark_spot() -> Vector2:
	if locked:
		var line := CardFaceInk.ground(card, 0.0) if card != null else 0.0
		return Vector2(0.0, (line - CardFaceInk.REST_HEIGHT) * 0.5 * unit)
	var inset := LONE_COUNT_AT if _look != null and _look.name_only else COUNT_AT
	return Vector2(size.x, -size.y) * 0.5 + inset * unit


func _paint_mark(shape: PaintedShape) -> void:
	if card == null:
		return
	var at := _mark_spot()
	if locked:
		UiPaint.draw_lock(shape, at, LOCK_RADIUS * unit)
		return
	if count <= 0 and mark.is_empty():
		return
	var said := mark if not mark.is_empty() else "%d/%d" % [count, limit]
	var px := LONE_COUNT_PX if _look.name_only else COUNT_PX
	SandMarks.tag(shape, at, said, roundi(px * unit))
