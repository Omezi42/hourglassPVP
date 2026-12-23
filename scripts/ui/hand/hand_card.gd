class_name HandCard
extends Node2D
## 動く札1枚(GameDesign.md 9章「札で読む」「操作」・Architecture.md 10.25節)。
## 手札の大きさから読める大きさまで1枚のまま育ち(`open`)、場の上ではほどけて器だけになる(`melt`)。
## 位置は札の中心。値を動かしたら `lay()` を1度呼ぶ。
##
## 止まっている間は面と器を1枚の絵で見せ、育つ・ほどける間だけ生のシェーダーと器に替える。
## 字と印は部品ごとに1度だけ描き、位置と大きさだけを動かす。

const SHADOW_CORNER := 5.5
const REST_BLUR := 10.0
const OPEN_BLUR := 13.0
const SHADOW_ALPHA := 0.5
const RING_GROW := 2.0
const RING_CORNER := 7.0
## 出せない札の沈み。面と、字。
const DIM_FACE := 0.66
const DIM_INK := 0.70
## ほどけるときに札が縮む割合と、面・字が消える区間。
const MELT_SHRINK := 0.62
const PLATE_FADE := Vector2(0.15, 0.8)
const INK_FADE := Vector2(0.0, 0.45)
const STAND_FADE := Vector2(0.3, 0.9)
const BRIEF_FADE := Vector2(0.0, 0.5)
const FULL_FADE := Vector2(0.45, 0.95)
## 面の砂の目の細かさ(1単位あたりの画素に掛ける)。
const FACE_DETAIL := 2.0
## 字を描き直す、大きさの食い違い。
const RESHARPEN := 0.02
const NOTE_PX := 9.5
const NOTE_MIN_PX := 17.0
const NOTE_PADDING := 0.7
const NOTE_ALPHA := 0.92
## 立っている器が浮いたとき、数字が付いて上がる割合。
const STAND_FOLLOW := 0.4
const EPSILON := 0.001

var look: CardFaceInk.Look
var unit := 1.0
var open := 0.0
var melt := 0.0
var dim := 0.0
## 縁の光(撃てる砂術・山札の一番上)と、その色。
var ring := 0.0
var ring_color := SandPalette.select
## 出せない理由。
var note := "":
	set(value):
		if note != value:
			note = value
			_note.repaint()
var note_alpha := 0.0
## 育ちきったときの `unit`(字を描く細かさを決める)。
var open_unit := 1.0
## ほどけた器を置く足元(画面の位置)・器の高さ・浮き。
var foot := Vector2.ZERO
var stand_height := CardView.BOARD_ART_SIDE
var stand_lift := 0.0

var _still := PaintedShape.new(_paint_still)
## 面の絵。出しているあいだ持ち続ける(`StillBaker.release()` に手放されないため)。
var _picture: Texture2D
var _live := Node2D.new()
var _shade := PaintedShape.new(_paint_shade)
var _ring := PaintedShape.new(_paint_ring)
var _scene: ColorRect
var _face_look: ShaderMaterial
var _vessel: HourglassVessel
var _parts := {}
var _densities := {}
var _stand := PaintedShape.new(_paint_stand)
var _note := PaintedShape.new(_paint_note)
var _laid_open := -1.0
var _laid_ring := -1.0
var _laid_grain := 0.0


func _init(card: CardData) -> void:
	look = CardFaceInk.Look.new(card)
	add_child(_ring)
	add_child(_still)
	add_child(_live)
	_live.visible = false
	for part: CardFaceInk.Part in look.parts():
		var shape := PaintedShape.new(_paint_part.bind(part))
		_parts[part] = shape
		_densities[part] = 1.0
		add_child(shape)
	add_child(_stand)
	add_child(_note)
	_stand.visible = false


func card_data() -> CardData:
	return look.card


## いま払うコスト。
func set_cost(cost: int) -> void:
	if look.cost != cost:
		look.cost = cost
		(_parts[CardFaceInk.Part.COST] as PaintedShape).repaint()


## 読む大きさで出す全文と、いまの状態の1行。
func set_words(blocks: Array, status := "") -> void:
	if look.blocks == blocks and look.status == status:
		return
	look.blocks = blocks
	look.status = status
	(_parts[CardFaceInk.Part.FULL] as PaintedShape).repaint()


## 場の駒のいまの値。
func set_stats(attack: int, health: int) -> void:
	look.attack = attack
	look.health = health


## 文字の大きさ・画面の向きが変わったとき。
func repaint() -> void:
	look.brief = CardWords.brief(look.card)
	for shape: PaintedShape in _parts.values():
		shape.repaint()
	_still.repaint()
	_stand.repaint()


func half() -> Vector2:
	return Vector2(CardFaceInk.WIDTH, CardFaceInk.height(look.card, open)) * unit * 0.5


## 画面の上で札が占める所(傾きは数えない)。
func rect() -> Rect2:
	return Rect2(position - half(), half() * 2.0)


## 動かした値を、面・器・字へ反映する。
func lay() -> void:
	var moving := open > EPSILON or melt > EPSILON
	if moving:
		_ensure_live()
		_lay_live()
	_live.visible = moving
	_still.visible = not moving
	if not moving:
		_still.scale = Vector2.ONE * unit
		var shade := lerpf(1.0, DIM_FACE, dim)
		_still.modulate = Color(shade, shade, shade)
		var grain := CardFaceArt.grain(_shown_width())
		if grain != _laid_grain:
			_laid_grain = grain
			_still.repaint()
	_lay_ring()
	_lay_parts()
	_lay_stand()
	_lay_note()


func _lay_parts() -> void:
	var u := unit * lerpf(1.0, MELT_SHRINK, smoothstep(0.0, 1.0, melt))
	var corner := -Vector2(CardFaceInk.WIDTH, CardFaceInk.height(look.card, open)) * 0.5
	var shown := 1.0 - smoothstep(INK_FADE.x, INK_FADE.y, melt)
	var shade := lerpf(1.0, DIM_INK, dim)
	for part: CardFaceInk.Part in _parts:
		var shape: PaintedShape = _parts[part]
		var alpha := shown
		if part == CardFaceInk.Part.BRIEF:
			alpha *= 1.0 - smoothstep(BRIEF_FADE.x, BRIEF_FADE.y, open)
		elif part == CardFaceInk.Part.FULL:
			alpha *= smoothstep(FULL_FADE.x, FULL_FADE.y, open)
		shape.visible = alpha > EPSILON
		if not shape.visible:
			continue
		var spot := CardFaceInk.spot(part, look, open)
		var density := _density(part)
		if absf(density / float(_densities[part]) - 1.0) > RESHARPEN:
			_densities[part] = density
			shape.repaint()
		shape.position = (corner + spot.at) * u
		shape.scale = Vector2.ONE * u * spot.zoom / float(_densities[part])
		shape.modulate = Color(shade, shade, shade, alpha)
	if look.card.is_spell or not _parts.has(CardFaceInk.Part.STAND_IN):
		return
	# 形がまだ無いカードは、仮の印が器の代わりに立つ。
	var mark: PaintedShape = _parts[CardFaceInk.Part.STAND_IN]
	var to := _foot_here() - Vector2(0.0, stand_height * 0.5 + stand_lift)
	mark.visible = true
	mark.modulate.a = 1.0
	mark.position = mark.position.lerp(to, smoothstep(0.0, 1.0, melt))


## 字を描く細かさ。育つ途中は育ちきった大きさ、止まっている間はいまの大きさで描く。
func _density(part: CardFaceInk.Part) -> float:
	var reading := open > EPSILON or part == CardFaceInk.Part.FULL
	var goal := 1.0 if reading else 0.0
	var size_px := maxf(open_unit, unit) if reading else unit
	if melt > EPSILON or absf(size_px / _densities[part] - 1.0) < RESHARPEN:
		return _densities[part]
	return size_px * CardFaceInk.spot(part, look, goal).zoom


func _lay_live() -> void:
	var u := unit * lerpf(1.0, MELT_SHRINK, smoothstep(0.0, 1.0, melt))
	var tall := CardFaceInk.height(look.card, open)
	var line := CardFaceInk.ground(look.card, open)
	var box := Vector2(CardFaceInk.WIDTH, tall)
	var plate := 1.0 - smoothstep(PLATE_FADE.x, PLATE_FADE.y, melt)
	var shade := lerpf(1.0, DIM_FACE, dim)
	_scene.position = -box * u * 0.5
	_scene.size = box * u
	_scene.modulate = Color(shade, shade, shade, plate)
	_face_look.set_shader_parameter("px", box)
	_face_look.set_shader_parameter("unit", u * FACE_DETAIL)
	_face_look.set_shader_parameter("ground", line)
	_shade.modulate.a = plate
	_shade.scale = Vector2.ONE * u
	if not is_equal_approx(_laid_open, open):
		_laid_open = open
		_shade.repaint()
	if _vessel == null:
		return
	var k := smoothstep(0.0, 1.0, melt)
	var on_card := Vector2(0.0, (line + CardFaceArt.VESSEL_SINK - tall * 0.5) * u)
	var to := _foot_here() - Vector2(0.0, stand_lift)
	_vessel.position = on_card.lerp(to, k)
	_vessel.rotation = lerpf(0.0, -rotation, k)
	var height := lerpf(CardFaceArt.vessel_height(look.card, line * u), stand_height, k)
	_vessel.scale = Vector2.ONE * height / HourglassForms.BOX.y
	var lit := lerpf(shade, 1.0, melt)
	_vessel.modulate = Color(lit, lit, lit)


func _foot_here() -> Vector2:
	return (foot - position).rotated(-rotation) / scale


func _lay_ring() -> void:
	_ring.visible = ring > EPSILON and melt < 1.0
	if not _ring.visible:
		return
	_ring.modulate = Color(ring_color, ring * (1.0 - melt))
	_ring.scale = Vector2.ONE * unit
	if not is_equal_approx(_laid_ring, open):
		_laid_ring = open
		_ring.repaint()


func _lay_stand() -> void:
	var shown := smoothstep(STAND_FADE.x, STAND_FADE.y, melt)
	_stand.visible = shown > EPSILON and not look.card.is_spell
	if not _stand.visible:
		return
	_stand.position = _foot_here() - Vector2(0.0, stand_lift * STAND_FOLLOW)
	_stand.rotation = -rotation
	_stand.modulate.a = shown


func _lay_note() -> void:
	_note.visible = note_alpha > EPSILON and not note.is_empty()
	if not _note.visible:
		return
	_note.position = Vector2(0.0, -half().y)
	_note.modulate.a = note_alpha


## 生の面と器を作る。はじめて育つ・ほどけるときに1度だけ。
func _ensure_live() -> void:
	if _scene != null:
		return
	var card := look.card
	_live.add_child(_shade)
	_scene = CardFaceArt.scene(card, Vector2(CardFaceInk.WIDTH, CardFaceInk.REST_HEIGHT))
	_scene.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face_look = _scene.material
	_live.add_child(_scene)
	if card.is_spell or not HourglassForms.has_vessel(card.art_key()):
		return
	_vessel = HourglassVessel.new()
	_vessel.show_form(card.art_key(), HourglassForms.BOX.y, live_vessel_pixels())
	_vessel.pour_stats(look.health, look.attack, card.total_sand)
	_live.add_child(_vessel)


## 生の器がいちばん大きく描かれる高さ(画素)。
static func live_vessel_pixels() -> float:
	return CardView.board_art_pixels()


func _paint_part(shape: PaintedShape, part: CardFaceInk.Part) -> void:
	CardFaceInk.paint(shape, part, look, Vector2.ZERO, _densities[part])


## 画面の画素で数えた札の幅。
func _shown_width() -> float:
	return CardFaceInk.WIDTH * unit * ScreenOrientation.pixel_scale()


func _paint_still(shape: PaintedShape) -> void:
	var box := Vector2(CardFaceInk.WIDTH, CardFaceInk.REST_HEIGHT)
	_picture = CardFaceArt.picture(look.card, box, _shown_width())
	shape.draw_texture_rect(_picture, CardFaceArt.picture_rect(Rect2(-box * 0.5, box)), false)


func _paint_shade(shape: PaintedShape) -> void:
	var box := Vector2(CardFaceInk.WIDTH, CardFaceInk.height(look.card, open))
	var blur := lerpf(REST_BLUR, OPEN_BLUR, open)
	var ci := shape.get_canvas_item()
	UiKit.shadow(ci, Rect2(-box * 0.5, box), SHADOW_CORNER, blur, SHADOW_ALPHA)


func _paint_ring(shape: PaintedShape) -> void:
	var box := Vector2(CardFaceInk.WIDTH, CardFaceInk.height(look.card, open))
	var grown := Rect2(-box * 0.5, box).grow(RING_GROW)
	UiKit.fill(shape.get_canvas_item(), UiKit.rr(grown, RING_CORNER), Color.WHITE)


## 出せない理由を、札の上に短く。`position` は札の上端の中央。
func _paint_note(shape: PaintedShape) -> void:
	var px := roundi(maxf(NOTE_PX * unit, NOTE_MIN_PX))
	var wide := CardFaceType.plain_width(note) * px
	var tall := px * 1.6
	var box := Rect2(-wide * 0.5 - px * NOTE_PADDING, -px * 0.55 - tall, 0.0, tall)
	box.size.x = wide + px * NOTE_PADDING * 2.0
	var plate := Color(look.palette.plate_low, NOTE_ALPHA)
	UiKit.fill(shape.get_canvas_item(), UiKit.rr(box, px * 0.35), plate)
	var at := Vector2(0.0, box.get_center().y + px * SandMarks.BASELINE)
	CardFaceType.line(shape, note, px, at, SandPalette.today().text, wide + 1.0)


## くぼみの上に立った器の数字。場の駒と同じ所に出す。
func _paint_stand(shape: PaintedShape) -> void:
	var layout := CardMatchLayout.current()
	var zoom := layout.row_scale(false)
	var radius := CardView.STAT_RADIUS * layout.stat_scale * layout.stat_text_factor() * zoom
	var side := CardView.BOARD_ART_SIDE * layout.stat_spread * zoom
	var y := -radius * CardView.STAT_RAISE
	var font := TextGlyphs.ui_font()
	var plate := look.palette.plate_low
	var attack := look.card.initial_attack
	var health := look.card.initial_health()
	SandMarks.number(shape, font, Vector2(-side, y), radius, attack, SandPalette.attack, plate)
	SandMarks.number(shape, font, Vector2(side, y), radius, health, SandPalette.health, plate)
