class_name AccountSample
extends Control
## アカウント画面の砂「対局ではこう見えます」(GameDesign.md 14章)。対局と同じ名札と、選んでいるプレイマットに立つ砂時計。
## エモートを選ぶと、名札の脇に吹き出しが出る。

const CAPTION := "対局ではこう見えます"
const CORNERS: Array[Vector2] = [
	Vector2(428.0, 600.0), Vector2(712.0, 600.0), Vector2(744.0, 704.0), Vector2(396.0, 704.0)
]
const PORTRAIT_CORNERS: Array[Vector2] = [
	Vector2(474.0, 1040.0), Vector2(676.0, 1040.0), Vector2(700.0, 1158.0), Vector2(450.0, 1158.0)
]
## 布に立てる砂時計と、その足元(布の中の割合)。
const PIECE := "sand"
const FOOT := Vector2(0.5, 0.74)
const HOP := 7.0
const HOP_SECONDS := 0.22
const BUBBLE_SECONDS := 2.4
const BUBBLE_FADE := 0.18

var _portrait := false
var _words := ""
var _mat := SandMat.new()
var _shade := SandFoot.new(SandFoot.Part.SHADOW)
var _piece := HourglassVessel.new()
var _tag := TagSample.new()
var _bubble := PaintedShape.new(_paint_bubble)
var _hop: Tween
var _fade: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble.modulate.a = 0.0
	for part: CanvasItem in [_mat, _shade, _piece, _tag, _bubble]:
		add_child(part)


func compose(portrait: bool) -> void:
	_portrait = portrait
	var corners := PORTRAIT_CORNERS if portrait else CORNERS
	_mat.lay(_ground(), PackedVector2Array(corners))
	_stand(corners)
	_tag.position = _tag_at()
	_tag.scale = Vector2.ONE * (1.36 if portrait else 1.0)
	_bubble.repaint()
	queue_redraw()


func show_profile(name: String, icon_id: String, title_id: String, mat_id: String) -> void:
	_mat.mat_id = mat_id
	_tag.write(_ground(), name.strip_edges(), title_id, icon_id)


func _stand(corners: Array[Vector2]) -> void:
	var tall := 92.0 if _portrait else 78.0
	var left := corners[0].lerp(corners[3], FOOT.y)
	var foot := left.lerp(corners[1].lerp(corners[2], FOOT.y), FOOT.x)
	var card := CardLibrary.find_by_id(PIECE)
	_shade.settle(_ground(), foot, foot, tall, 1.0)
	_piece.show_form(PIECE, tall, tall * ScreenOrientation.pixel_scale())
	_piece.position = foot
	_piece.pour_stats(card.initial_health(), card.initial_attack, card.total_sand)


## 選んだ瞬間、名札が小さく跳ねる。
func hop() -> void:
	if _hop != null and _hop.is_valid():
		_hop.kill()
	_hop = create_tween()
	_hop.tween_method(_rise, 0.0, 1.0, HOP_SECONDS)


func say(words: String) -> void:
	_words = words
	_bubble.repaint()
	if _fade != null and _fade.is_valid():
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_bubble, "modulate:a", 1.0, BUBBLE_FADE)
	_fade.tween_interval(BUBBLE_SECONDS)
	_fade.tween_property(_bubble, "modulate:a", 0.0, BUBBLE_FADE)


func _rise(gone: float) -> void:
	_tag.position = _tag_at() - Vector2(0.0, HOP * sin(gone * PI))


func _tag_at() -> Vector2:
	return Vector2(28.0, 1026.0) if _portrait else Vector2(48.0, 594.0)


func _ground() -> SandGround:
	return SandLand.ground_of(AccountFace.POSE)


func _draw() -> void:
	var at := Vector2(40.0, 1010.0) if _portrait else Vector2(56.0, 582.0)
	SandText.line(self, CAPTION, at, 21 if _portrait else 15, SandPalette.today().ink_soft)


func _paint_bubble(shape: PaintedShape) -> void:
	if _words.is_empty():
		return
	var room := 312.0 if _portrait else 300.0
	var px := SandText.fit(_words, 26 if _portrait else 21, room - EmoteBubble.BUBBLE_PADDING.x * 2)
	var at := Vector2(396.0, 1034.0) if _portrait else Vector2(336.0, 594.0)
	EmoteBubble.paint(shape, Rect2(at, EmoteBubble.area_of(_words, px)), _words, px)
