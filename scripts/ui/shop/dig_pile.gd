class_name DigPile
extends SandTap
## 開封の砂の山1つ(GameDesign.md 21章「開封」)。頂から中のレアリティの光が漏れ、掘り出すと札が砂から立つ。
## 進行は `PackDig` が受け持ち、ここは1つぶんの姿だけを持つ。

signal aimed(tile: CardTile)
signal left

## 札の幅に対する、山の大きさ・押せる高さ・光の柱。
const PILE := 1.22
const TOUCH := 0.72
const BEAM := Vector2(0.20, 1.02)
const BEAM_FOOT := 0.05
const BEAM_STEPS := 6
const BEAM_ALPHA := 0.72
const TIP := Vector2(0.24, 0.12)
const PULSE := Vector2(0.62, 1.0)
const PULSE_SECONDS := 1.1
## 掘り出したあとに、札の裾へ残る砂。
const REST_PILE := 0.13
## これより低い山は描かない(線だけが残るため)。
const FLAT := 0.03
const HEADROOM := 40.0
const RISE_SECONDS := 0.42
const SWELL := 0.26
const HOVER_SWELL := 0.07
const CAPTION_DROP := 1.7
const NOTE_DROP := 1.45
const NOTE_RATIO := 0.84
const FADED := 0.34

var card: CardData
var overflow := false
var dug := false
var caption := ""
var note := ""
var tile := CardTile.new()
var _foot := Vector2.ZERO
var _wide := 0.0
var _px := 16
var _grown := 0.0
var _beam := PaintedShape.new(_paint_beam)
var _hole := Control.new()
var _mound := SandFoot.new(SandFoot.Part.PILE)
var _words := PaintedShape.new(_paint_words)
var _pulse: Tween


func _init(p_card: CardData, p_overflow: bool) -> void:
	super()
	card = p_card
	overflow = p_overflow
	_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.clip_contents = true
	_hole.add_child(tile)
	for part: CanvasItem in [_beam, _hole, _mound, _words]:
		add_child(part)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.aimed.connect(aimed.emit)
	tile.left.connect(left.emit)
	_words.modulate.a = 0.0
	felt.connect(_shape)


func _ready() -> void:
	_pulse = create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	_pulse.tween_property(_beam, "modulate:a", PULSE.x, PULSE_SECONDS)
	_pulse.tween_property(_beam, "modulate:a", PULSE.y, PULSE_SECONDS)


## `foot` は山の足元(画面の上)、`wide` は札の幅。
func arrange(foot: Vector2, wide: float, px: int, ground: SandGround) -> void:
	_foot = foot
	_wide = wide
	_px = px
	size = Vector2(wide * PILE, wide * TOUCH)
	position = foot - Vector2(size.x * 0.5, size.y * 0.86)
	tile.show_card(card, wide / CardFaceInk.WIDTH)
	_hole.size = Vector2(tile.size.x + HEADROOM * 2.0, tile.size.y + HEADROOM)
	_hole.position = _base() - Vector2(_hole.size.x * 0.5, _hole.size.y)
	_mound.settle(ground, foot, _base(), wide * PILE / SandFoot.HALF_WIDTH * 0.5, 1.0)
	_beam.position = _base()
	_words.position = _base()
	_beam.repaint()
	_words.repaint()
	_rise(1.0 if dug else 0.0)
	_shape()


## 山が盛り上がる(0〜1)。
func grow(value: float) -> void:
	_grown = value
	_shape()


## 札を砂から立てる。
func dig() -> Tween:
	dug = true
	disabled = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_part, 1.0, 0.0, RISE_SECONDS * 0.7).set_ease(Tween.EASE_OUT)
	(
		tween
		. tween_method(_rise, 0.0, 1.0, RISE_SECONDS)
		. set_delay(RISE_SECONDS * 0.16)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)
	return tween


## 札が立ち終えた姿にする(レジェンドが列へ戻ったとき)。
func stand() -> void:
	dug = true
	disabled = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rise(1.0)
	_shape()


## 山がふくらみ、光が隙間から溢れる(エピック)。
func swell(value: float) -> void:
	_mound.grow = _grown * (1.0 + SWELL * value)
	_beam.scale = Vector2(1.0 + value * 2.2, 1.0 + value * 0.25)


## 札の下に、所持の数を出す。
func tell() -> Tween:
	_words.repaint()
	tile.mouse_filter = Control.MOUSE_FILTER_STOP
	var tween := create_tween().set_parallel(true)
	tween.tween_property(_words, "modulate:a", 1.0, UiPalette.DUR_HOVER)
	if overflow:
		tween.tween_property(tile, "modulate:a", FADED, UiPalette.DUR_SHOW)
	return tween


## 山の頂(画面の上)。
func peak() -> Vector2:
	return _foot - Vector2(0.0, _tall() * _grown)


## 立った札の範囲(画面の上)。
func card_rect() -> Rect2:
	return Rect2(_foot - Vector2(tile.size.x * 0.5, tile.size.y), tile.size)


func _tall() -> float:
	return _wide * PILE / SandFoot.HALF_WIDTH * 0.5 * SandFoot.PILE_RISE


func _base() -> Vector2:
	return _foot - position


func _part(value: float) -> void:
	_mound.grow = lerpf(REST_PILE, _grown, value)
	_beam.scale = Vector2(1.0 + (1.0 - value) * 1.6, value)


func _rise(value: float) -> void:
	tile.position = Vector2(HEADROOM, HEADROOM + tile.size.y * (1.0 - value))
	tile.visible = value > 0.0
	# 立ちきったら、触れて浮く札が切れないようにする。
	_hole.clip_contents = value < 1.0


func _shape() -> void:
	_mound.visible = dug or _grown > FLAT
	if dug:
		_mound.grow = REST_PILE
		_beam.visible = false
		return
	_mound.grow = _grown * (1.0 + HOVER_SWELL * _hover * (1.0 - _press))
	_beam.scale = Vector2(1.0, _grown)
	_beam.visible = card.rarity != CardEnums.Rarity.COMMON


## 頂から細く漏れる光。山の後ろに描き、足元は砂に隠れる。
func _paint_beam(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	var hue := RarityPaint.color(card.rarity)
	var top := -_tall()
	var low := top * 0.55
	var high := top - _wide * BEAM.y
	for i in BEAM_STEPS:
		var rate := float(i + 1) / BEAM_STEPS
		var foot := _wide * BEAM_FOOT * rate
		var head := _wide * BEAM.x * 0.5 * rate
		var points := PackedVector2Array(
			[Vector2(-foot, low), Vector2(foot, low), Vector2(head, high), Vector2(-head, high)]
		)
		var lit := Color(hue.lightened(0.35 * (1.0 - rate)), BEAM_ALPHA / BEAM_STEPS * 1.6)
		var dark := Color(lit, 0.0)
		ShapePaint.polygon(ci, points, PackedColorArray([lit, lit, dark, dark]))
	UiKit.glow(ci, Vector2(0.0, top), TIP * _wide * 1.7, Color(hue, 0.65))
	UiKit.glow(ci, Vector2(0.0, top), TIP * _wide * 0.7, Color(hue.lightened(0.6), 0.9))


func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var at := Vector2(0.0, _px * CAPTION_DROP)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	SandText.line(shape, caption, at, _px, palette.ink, middle)
	if not note.is_empty():
		at.y += _px * NOTE_DROP
		SandText.line(shape, note, at, roundi(_px * NOTE_RATIO), palette.ink_soft, middle)
