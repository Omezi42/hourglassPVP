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
## 払いきる長さ(札の幅に対する比)と、払いきったときに札が出ている高さ・山が低くなる割合・山が寄る幅。
const REACH := 0.95
const PEEK := 0.55
const LEVEL := 0.74
const SHOVE := 0.09
## 押しているあいだ、山がへこむ割合。
const DENT := 0.12
## 払うと光が広がる量と、立ち上がるあいだに広がりきる幅。
const BEAM_CLEARED := 1.8
const BEAM_PARTED := 2.6
## 払って出てきた札の裾に寄る砂。
const DRIFT := 1.3
const DRIFT_PACE := 8.0
## 払ったぶんだけ、残りの立ち上がりを短くする割合。
const QUICKEN := 0.45

var card: CardData
var overflow := false
var dug := false
## 掘り出しが決まった(立ち上がる順を待っているあいだも含む)。
var taken := false
## 払った量(0〜1)。
var cleared := 0.0
var caption := ""
var note := ""
var tile := CardTile.new()
var _foot := Vector2.ZERO
var _wide := 0.0
var _px := 16
var _grown := 0.0
var _beam := PaintedShape.new(_paint_beam)
var _hole := Control.new()
var _drift := SandFoot.new(SandFoot.Part.DRIFT)
var _mound := SandFoot.new(SandFoot.Part.PILE)
var _mound_at := 0.0
## 山が払われて寄った向き(-1〜1)。
var _way := 0.0
var _words := PaintedShape.new(_paint_words)
var _pulse: Tween


func _init(p_card: CardData, p_overflow: bool) -> void:
	super()
	card = p_card
	overflow = p_overflow
	_hole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hole.clip_contents = true
	_hole.add_child(tile)
	for part: CanvasItem in [_beam, _hole, _drift, _mound, _words]:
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


## 払っているあいだも、押した山はへこんだまま。指を離すと戻る。
func _give_up() -> void:
	pass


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
	_mound_at = _mound.position.x
	_drift.settle(ground, foot, _base(), wide * DRIFT, 1.0)
	_beam.position = _base()
	_words.position = _base()
	_beam.repaint()
	_words.repaint()
	if dug:
		_rest()
	else:
		_shape()


## 山が盛り上がる(0〜1)。
func grow(value: float) -> void:
	_grown = value
	_shape()


## 指が山の上を横へ動いた長さ(向き付き)だけ、砂がよける。
func sweep(by: float) -> void:
	var share := by / (_wide * REACH)
	cleared = minf(cleared + absf(share), 1.0)
	_way = clampf(_way + share, -1.0, 1.0)
	_shape()


## 札を砂から立てる。払って途中まで出ていれば、そこから続ける。
func dig() -> Tween:
	var seconds := RISE_SECONDS * (1.0 - QUICKEN * cleared)
	var from := _peek()
	var before := [_mound.grow, _mound.position.x, _beam.scale.x, _drift.grow]
	_close()
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_part.bind(before), 1.0, 0.0, seconds * 0.7).set_ease(Tween.EASE_OUT)
	var rise := tween.tween_method(_rise, from, 1.0, seconds)
	rise.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	return tween


## 札が立ち終えた姿にする(レジェンドが列へ戻ったとき)。
func stand() -> void:
	_close()
	_rest()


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


func half() -> float:
	return _wide * PILE * 0.5


func foot() -> Vector2:
	return _foot


## もう押せない。
func _close() -> void:
	dug = true
	taken = true
	disabled = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 払って見えている札の高さ。レジェンドは見せ場まで出さず、光だけを広げる。
func _peek() -> float:
	return 0.0 if card.rarity == CardEnums.Rarity.LEGENDARY else cleared * PEEK


## 砂が左右へ払われる(1 → 0)。`before` は払われる前の、山の高さ・位置・光の幅・裾の砂。
func _part(value: float, before: Array) -> void:
	_mound.grow = lerpf(REST_PILE, before[0], value)
	_mound.position.x = lerpf(_mound_at, before[1], value)
	_beam.scale = Vector2(lerpf(BEAM_PARTED, before[2], value), value)
	_drift.grow = before[3] * value
	_drift.visible = _drift.grow > FLAT


func _rest() -> void:
	_mound.visible = true
	_mound.grow = REST_PILE
	_mound.position.x = _mound_at
	_beam.visible = false
	_drift.visible = false
	_rise(1.0)


func _rise(value: float) -> void:
	tile.position = Vector2(HEADROOM, HEADROOM + tile.size.y * (1.0 - value))
	tile.visible = value > 0.0
	# 立ちきったら、触れて浮く札が切れないようにする。
	_hole.clip_contents = value < 1.0


func _shape() -> void:
	if dug:
		return
	_mound.visible = _grown > FLAT
	var swell_up := HOVER_SWELL * _hover * (1.0 - _press)
	_mound.grow = _grown * (1.0 + swell_up) * (1.0 - LEVEL * cleared) * (1.0 - DENT * _press)
	_mound.position.x = _mound_at + _way * _wide * SHOVE
	_drift.grow = minf(_peek() * DRIFT_PACE, 1.0) * _grown
	_drift.visible = _drift.grow > FLAT
	_beam.scale = Vector2(1.0 + BEAM_CLEARED * cleared, _grown)
	_beam.visible = card.rarity != CardEnums.Rarity.COMMON
	_rise(_peek())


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
