class_name PuzzleGlass
extends Node2D
## 砂に立つ問題1つ(GameDesign.md 24章)。原点は足元の中央。
## まだの問題は砂が上にあり、解いた問題は落ちきっている。

const FORM := "sand"
const FULL := 0.9
## 選んでいるときの大きさ。
const BIG := 1.16
const CHOOSE_SECONDS := 0.2
const HOVER_RISE := 0.05
## 落ちきったあとの小さな跳ね。
const HOP := 0.10
const HOP_FROM := 0.86
const POUR_CLOSE := 0.06
## 選んでいる印の輪(器の高さに対する比)。図鑑の輪と同じ形。
const RING := Vector2(0.48, 0.09)
const RING_START := 1.3
const RING_WIDTH := 0.032
const RING_SEGMENTS := 48

var stage: PuzzleStageData
var solved := false
var _tall := 100.0
var _body := Node2D.new()
var _vessel := HourglassVessel.new()
var _ring_shape := PaintedShape.new(_paint_ring)
var _shade := SandFoot.new(SandFoot.Part.SHADOW)
var _drift := SandFoot.new(SandFoot.Part.DRIFT)
var _chosen := 0.0
var _hover := 0.0
var _hop := 0.0
var _choose_tween: Tween
var _hover_tween: Tween


func _init(p_stage: PuzzleStageData) -> void:
	stage = p_stage
	_body.add_child(_vessel)
	for part: CanvasItem in [_shade, _ring_shape, _body, _drift]:
		add_child(part)


## `foot` は足元の画面の上の点。
func stand(foot: Vector2, tall: float, ground: SandGround) -> void:
	position = foot
	_tall = tall
	_vessel.show_form(FORM, tall, tall * BIG * ScreenOrientation.pixel_scale())
	for part: SandFoot in [_shade, _drift]:
		part.settle(ground, foot, Vector2.ZERO, tall, 1.0)
	show_solved(solved)
	_lay()


func show_solved(on: bool) -> void:
	solved = on
	_vessel.pour(0.0 if on else FULL, FULL if on else 0.0)


## 砂が落ちきるまでの進み(0〜1)。
func drain(gone: float) -> void:
	var fallen := clampf(gone / HOP_FROM, 0.0, 1.0)
	var flow := (
		smoothstep(0.0, POUR_CLOSE, fallen) * (1.0 - smoothstep(1.0 - POUR_CLOSE, 1.0, fallen))
	)
	_vessel.pour(FULL * (1.0 - fallen), FULL * fallen, 0.0, flow)
	_hop = sin(clampf((gone - HOP_FROM) / (1.0 - HOP_FROM), 0.0, 1.0) * PI)
	_lay()


func choose(on: bool, moving := true) -> void:
	_stop(_choose_tween)
	var goal := 1.0 if on else 0.0
	if not moving:
		_set_chosen(goal)
		return
	_choose_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_choose_tween.tween_method(_set_chosen, _chosen, goal, CHOOSE_SECONDS)


func hover(on: bool) -> void:
	_stop(_hover_tween)
	_hover_tween = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hover_tween.tween_method(_set_hover, _hover, 1.0 if on else 0.0, UiPalette.DUR_HOVER)


func _set_chosen(value: float) -> void:
	_chosen = value
	_ring_shape.repaint()
	_lay()


func _set_hover(value: float) -> void:
	_hover = value
	_lay()


func _lay() -> void:
	_body.scale = Vector2.ONE * lerpf(1.0, BIG, _chosen)
	_body.position.y = -(HOVER_RISE * _hover * (1.0 - _chosen) + HOP * _hop) * _tall


func _paint_ring(shape: PaintedShape) -> void:
	if _chosen <= 0.0:
		return
	UiPaint.draw_ellipse_ring(
		shape.get_canvas_item(),
		Vector2.ZERO,
		RING * _tall * BIG * lerpf(RING_START, 1.0, _chosen),
		Color(SandPalette.select, _chosen),
		RING_WIDTH * _tall,
		RING_SEGMENTS
	)


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
