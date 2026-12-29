class_name AlmanacPiece
extends SandTap
## 砂丘に立つカード1種(GameDesign.md 9章「砂時計図鑑」)。持っていないカードは砂に埋もれ、天辺と通し番号だけが見える。

signal picked(card: CardData)
## 埋もれているカードを押した。`at` は砂の盛り上がり(画面の上)。
signal poked(at: Vector2)

const RISE := 0.05
const SINK := 0.04
const STAND_SECONDS := 0.2
const GLIDE_SECONDS := 0.24
const RING_SECONDS := 0.12
## 砂に隠れている割合。器・砂術の札。
const FOOT := 0.02
const BURIED_VESSEL := 0.63
const BURIED_SPELL := 0.6
## 埋もれている間は、触れるとわずかに動く。
const STIR := 0.05
const STIR_SECONDS := 0.22
const DIM := 0.42
const SHADOW_AT := Vector2(0.06, 0.0)
const SHADOW := Vector2(0.42, 0.06)
const SHADOW_ALPHA := 0.4
## 選んでいる印の輪(器の高さに対する比)。
const RING := Vector2(0.48, 0.09)
const RING_START := 1.3
const RING_WIDTH := 0.032
const RING_SEGMENTS := 48
## 砂術の札の高さと傾き。
const SPELL_TALL := 0.88
const SPELL_TILT := -0.07
const SPELL_TAG := "術"
const SPELL_TAG_AT := Vector2(0.27, -0.13)
const SPELL_TAG_PX := 0.17
const ROOM_ABOVE := 1.35
const NUMBER := "No.%03d"
const BASELINE := 0.36
## 名前は、隣との間をこれだけ残して枠いっぱいまで使う。
const NAME_GAP := 4.0

var card: CardData
var number := 0
var buried := false
var goal := Vector2.ZERO
## 名前と数字を添えない(ショップの「収録カード」の並び)。
var bare := false
var _tall := 90.0
var _name_px := 14
var _name_drop := 20.0
## 砂の上へ出ている割合。
var _rise := 1.0
var _ring := 0.0
var _stir := 0.0
var _hole := Control.new()
var _body := PaintedShape.new(_paint_body)
var _drift := SandFoot.new(SandFoot.Part.DRIFT)
var _marks := PaintedShape.new(_paint_marks)
var _glide: Tween
var _growth: Tween
var _ring_tween: Tween
var _stir_tween: Tween


func _init() -> void:
	super()
	_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.add_child(_body)
	for part: CanvasItem in [_hole, _drift, _marks]:
		add_child(part)
	felt.connect(_lay)
	pressed.connect(func() -> void: picked.emit(card))
	gui_input.connect(_on_input)


## 枠の大きさ・器の高さ・名前の字。
func fit(p_size: Vector2, tall: float, name_px: int, name_drop: float) -> void:
	size = p_size
	_tall = tall
	_name_px = name_px
	_name_drop = name_drop
	_hole.position = Vector2(0.0, foot().y - _tall * ROOM_ABOVE)
	_hole.size = Vector2(size.x, _tall * ROOM_ABOVE + 1.0)


func show_card(p_card: CardData, p_number: int, p_buried: bool) -> void:
	card = p_card
	number = p_number
	buried = p_buried
	disabled = buried
	mouse_default_cursor_shape = CURSOR_ARROW if buried else CURSOR_POINTING_HAND
	_hole.clip_contents = buried
	_body.modulate = _tone()
	_marks.visible = not buried and not bare
	_ring = 0.0
	_stir = 0.0
	_body.repaint()
	_marks.repaint()
	queue_redraw()
	_lay()


## 器の足元(枠の中)。
func foot() -> Vector2:
	return Vector2(size.x * 0.5, size.y - _name_drop - _name_px * 0.5)


## 器の見えている範囲(画面の上)。
func body_rect() -> Rect2:
	var wide := _tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	return Rect2(global_position + foot() - Vector2(wide * 0.5, _tall), Vector2(wide, _tall))


## 足元の砂を、画面の上の `on_screen` の地形に合わせる。
func sit(ground: SandGround, on_screen: Vector2) -> void:
	_drift.settle(ground, on_screen, foot(), _tall, 1.0)


func slide(on_screen: Vector2) -> void:
	_drift.slide(on_screen)


func choose(on: bool, moving := true) -> void:
	_stop(_ring_tween)
	if not on or not moving:
		_set_ring(1.0 if on else 0.0)
		return
	_ring_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_ring_tween.tween_method(_set_ring, 0.0, 1.0, RING_SECONDS)


## 砂から立ち上がる。
func stand_up(delay := 0.0) -> void:
	_stop(_growth)
	_set_rise(0.0)
	_growth = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_growth.tween_method(_set_rise, 0.0, 1.0, STAND_SECONDS).set_delay(delay)


func settle(at: Vector2) -> void:
	_stop(_glide)
	_stop(_growth)
	goal = at
	position = at
	_set_rise(1.0)


func glide(to: Vector2) -> void:
	_stop(_glide)
	goal = to
	_glide = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_glide.tween_property(self, "position", to, GLIDE_SECONDS)


func _set_rise(value: float) -> void:
	_rise = value
	_lay()


func _set_ring(value: float) -> void:
	_ring = value
	queue_redraw()


func _set_stir(value: float) -> void:
	_stir = value
	_lay()


func _lay() -> void:
	var lift := _press * SINK - _hover * (1.0 - _press) * RISE
	var sunk := _sunk() - STIR * sin(_stir * PI) if buried else FOOT + lift
	var at := Vector2(size.x * 0.5, _tall * (ROOM_ABOVE + sunk))
	_body.position = at
	_body.scale = Vector2.ONE * maxf(_rise, 0.0)
	_marks.position = _hole.position + at
	_marks.scale = _body.scale


func _sunk() -> float:
	if card == null:
		return 0.0
	return BURIED_SPELL if card.is_spell else BURIED_VESSEL


func _tone() -> Color:
	return SandPalette.today().far_shade.lerp(Color.WHITE, DIM) if buried else Color.WHITE


## 埋もれているカードは開かない。押したことだけを、砂が跳ねて返す。
func _on_input(event: InputEvent) -> void:
	var press := event as InputEventMouseButton
	if not buried or press == null or press.pressed or press.button_index != MOUSE_BUTTON_LEFT:
		return
	if not Rect2(Vector2.ZERO, size).has_point(press.position):
		return
	_stop(_stir_tween)
	_stir_tween = create_tween()
	_stir_tween.tween_method(_set_stir, 0.0, 1.0, STIR_SECONDS)
	poked.emit(global_position + foot())


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


# --- 描画 ---------------------------------------------------------------


func _draw() -> void:
	if card == null:
		return
	var palette := SandPalette.today()
	var ci := get_canvas_item()
	var shade := Color(palette.plate_low, SHADOW_ALPHA)
	UiKit.glow(ci, foot() + SHADOW_AT * _tall, SHADOW * _tall, shade)
	if _ring > 0.0:
		var tone := Color(SandPalette.select, _ring)
		var radius := RING * _tall * lerpf(RING_START, 1.0, _ring)
		UiPaint.draw_ellipse_ring(ci, foot(), radius, tone, RING_WIDTH * _tall, RING_SEGMENTS)
	if bare:
		return
	var at := Vector2(size.x * 0.5, size.y - _name_px * 0.5)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var room := size.x - NAME_GAP
	if buried:
		SandText.line(self, NUMBER % number, at, _name_px, palette.ink_soft, middle, room)
	else:
		SandText.line(self, card.display_name, at, _name_px, palette.ink, middle, room)


func _paint_body(shape: PaintedShape) -> void:
	if card != null:
		paint(shape, _tall, card)


## 足元を原点に、器(砂術は砂の模様の札)を描く。`tilt` は砂術の札の傾き。
static func paint(canvas: PaintedShape, tall: float, of: CardData, tilt := SPELL_TILT) -> void:
	if not of.is_spell:
		SandMarks.likeness(canvas, Vector2.ZERO, tall, of)
		return
	var face := _spell_face(tall)
	var picture := _spell_picture(of, face, StillBaker.Rank.NOW)
	canvas.draw_set_transform(Vector2.ZERO, tilt)
	var box := Rect2(Vector2(-face.x * 0.5, -face.y), face)
	canvas.draw_texture_rect(picture, CardFaceArt.picture_rect(box), false)
	canvas.draw_set_transform_matrix(Transform2D.IDENTITY)


## `paint()` が使う絵を、出る前に作っておくよう頼む。
static func prepare(tall: float, of: CardData) -> void:
	if of.is_spell:
		_spell_picture(of, _spell_face(tall), StillBaker.Rank.LATER)
	else:
		HourglassArt.texture(of.art_key(), HourglassArt.State.FALLING, StillBaker.Rank.LATER)


static func _spell_face(tall: float) -> Vector2:
	var high := tall * SPELL_TALL
	return Vector2(high * CardView.HAND_SIZE_PX.x / CardView.HAND_SIZE_PX.y, high)


static func _spell_picture(of: CardData, face: Vector2, rank: StillBaker.Rank) -> Texture2D:
	var pixels := face.x * ScreenOrientation.pixel_scale()
	return CardFaceArt.picture(of, CardView.HAND_SIZE_PX, pixels, rank)


func _paint_marks(shape: PaintedShape) -> void:
	if card == null:
		return
	SandMarks.numbers(shape, _tall, card)
	if card.is_spell:
		var px := maxi(roundi(_tall * SPELL_TAG_PX), SandText.MIN_PX)
		SandMarks.tag(shape, SPELL_TAG_AT * _tall, SPELL_TAG, px)
