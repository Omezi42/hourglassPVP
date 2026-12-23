class_name VesselFlight
extends RefCounted
## 一覧の札と砂丘のあいだを、そのカードの器が弧を描いて飛ぶ(GameDesign.md 9章「操作への反応」)。

const SECONDS := 0.26
## 弧の高さ(飛ぶ距離に対する比)と、その上限。
const ARC := 0.22
const ARC_MAX := 90.0
const TILT := 0.22
const FADE_FROM := 0.78


## `from` / `to` は器の矩形(画面の上)。着いたら `landed` を呼ぶ。`fades` のとき、着き際に薄れて消える。
static func fly(
	root: Control, card: CardData, from: Rect2, to: Rect2, landed := Callable(), fades := false
) -> void:
	var tall := maxf(from.size.y, to.size.y)
	fly_shape(
		root,
		func(canvas: PaintedShape) -> void: SandMarks.likeness(canvas, Vector2.ZERO, tall, card),
		from,
		to,
		landed,
		fades
	)


## 器のほかの姿で飛ぶ。`painter` は、`from` と `to` の高いほうの高さで、足元を原点に描く。
static func fly_shape(
	root: Control, painter: Callable, from: Rect2, to: Rect2, landed := Callable(), fades := false
) -> void:
	var tall := maxf(from.size.y, to.size.y)
	var shape := PaintedShape.new(painter)
	root.add_child(shape)
	var home := root.get_global_transform().affine_inverse()
	var start := home * _foot(from)
	var goal := home * _foot(to)
	var arc := minf(start.distance_to(goal) * ARC, ARC_MAX)
	var way := signf(goal.x - start.x)
	var place := func(gone: float) -> void:
		var over := sin(gone * PI)
		shape.position = start.lerp(goal, gone) - Vector2(0.0, arc * over)
		shape.rotation = TILT * over * way
		shape.scale = Vector2.ONE * lerpf(from.size.y, to.size.y, gone) / tall
		if fades:
			shape.modulate.a = 1.0 - smoothstep(FADE_FROM, 1.0, gone)
	place.call(0.0)
	var tween := shape.create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(place, 0.0, 1.0, SECONDS)
	if landed.is_valid():
		tween.tween_callback(landed)
	tween.tween_callback(shape.queue_free)


static func _foot(rect: Rect2) -> Vector2:
	return Vector2(rect.get_center().x, rect.end.y)
