class_name GateStand
extends Node2D
## 稜線に立つ器1つ(GameDesign.md 27章「関門の画面」)。足元の影と粒は自分が持ち、器(`body`)は、
## 埋もれているあいだは砂の面の後ろ、砂の上へ出たら手前の層へ移る。
##
## `up` 1つで動かす: 0 = 埋もれて傾き暗い、`OUT` = 足が砂から離れる、1 = 砂の上に立つ。

## 器が砂の上へ出た。
signal surfaced

const OUT := 0.62
## 埋もれている割合(まだ越えていないもの / まだ現れていない主)。
const SUNK := 0.42
const HIDDEN := 0.62
const TILTS: Array[float] = [0.12, -0.09, 0.07, -0.14, 0.10]
## 埋もれているあいだの明るさ。
const DIM := 0.62
const HIDDEN_DIM := 0.34
const HOVER_LIGHT := 0.18
## 立った足が、尾根の線より手前(下)へ出る量と、着く前の小さな跳ね。
const FOOT := 0.09
const HOP := 0.10
const HOVER_RISE := 0.06
## 描いておく大きさ。
const BASE := 100.0
const SHADOW_AT := Vector2(0.06, 0.0)
const SHADOW := Vector2(0.42, 0.05)
const SHADOW_ALPHA := 0.55
## 粒の、尾根からの高さと半径(横 / 縦)。
const LIGHT_DROP := Vector2(34.0, 40.0)
const LIGHT_RADIUS := Vector2(3.8, 5.0)
const FULL := 0.5

var gate: SoloGateData
var body := Node2D.new()
## 灯っている粒の数。
var lit := 0
var appeared := true
var up := 0.0
## 器の高さ。
var tall := BASE
var _vessel := HourglassVessel.new()
var _shadow := PaintedShape.new(_paint_shadow)
var _lights := PaintedShape.new(_paint_lights)
var _tilt := 0.0
var _hover := 0.0
var _hover_tween: Tween
var _behind: Control
var _front: Control
var _portrait := false
## 尾根の上の点。
var _spot := Vector2.ZERO


func _init(p_gate: SoloGateData, number: int) -> void:
	gate = p_gate
	_tilt = TILTS[number % TILTS.size()]
	add_child(_shadow)
	add_child(_lights)
	body.add_child(_vessel)


## 器を置く2つの層(砂の面の後ろ / 手前)。
func settle_in(behind: Control, front: Control, portrait: bool) -> void:
	_behind = behind
	_front = front
	_portrait = portrait
	_move_to(front, self)
	_put_body(front if up > OUT else behind)
	_shadow.repaint()
	_lights.repaint()


func show_state(p_lit: int, p_appeared: bool) -> void:
	lit = p_lit
	appeared = p_appeared
	_lights.visible = appeared
	_lights.repaint()


func light_count() -> int:
	return 1 if gate.is_boss() else GateLights.LEVELS


func light_at(i: int) -> Vector2:
	return GateLights.light_at(position + _lights.position, i, _light_radius(), light_count())


func rest_up() -> float:
	return 1.0 if lit > 0 and appeared else 0.0


## `spot` は尾根の上の点、`tall` は器の高さ。
func place(spot: Vector2, p_tall: float, p_up: float) -> void:
	var was_out := up > OUT
	_spot = spot
	tall = p_tall
	up = p_up
	if _vessel.art_key != gate.vessel:
		_vessel.show_form(gate.vessel, BASE, BASE)
	var out := up > OUT
	if out != was_out or body.get_parent() == null:
		_put_body(_front if out else _behind)
		if out:
			surfaced.emit()
	_apply()


## 大きく出すときの細かさにする。
func sharpen(height: float) -> void:
	_vessel.show_form(gate.vessel, BASE, height * ScreenOrientation.pixel_scale())
	_apply()


func bring_forward() -> void:
	if body.get_parent() == _front:
		_front.move_child(body, -1)


func hover(on: bool) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hover_tween.tween_method(_set_hover, _hover, 1.0 if on else 0.0, UiPalette.DUR_HOVER)


func _set_hover(value: float) -> void:
	_hover = value
	_apply()


func _apply() -> void:
	var sunk := SUNK if appeared else HIDDEN
	var landed := clampf((up - OUT) / (1.0 - OUT), 0.0, 1.0)
	var drop := sunk * (1.0 - minf(up / OUT, 1.0))
	drop += FOOT * landed - HOP * sin(landed * PI)
	position = _spot
	body.position = _spot + Vector2(0.0, (drop - HOVER_RISE * _hover) * tall)
	body.rotation = _tilt * (1.0 - minf(up / OUT, 1.0))
	body.scale = Vector2.ONE * tall / BASE
	_shadow.position = (SHADOW_AT + Vector2(0.0, FOOT)) * tall
	_shadow.scale = body.scale
	_shadow.modulate.a = landed
	_lights.position.y = LIGHT_DROP.y if _portrait else LIGHT_DROP.x
	var dim := minf((DIM if appeared else HIDDEN_DIM) + HOVER_LIGHT * _hover, 1.0)
	body.modulate = SandPalette.today().far_shade.lerp(Color.WHITE, lerpf(dim, 1.0, up))
	_vessel.pour(FULL * up, 1.0 - FULL * up, 0.0, up)


func _put_body(layer: Control) -> void:
	_move_to(layer, body)


static func _move_to(layer: Control, node: Node2D) -> void:
	if node.get_parent() == layer:
		return
	if node.get_parent() == null:
		layer.add_child(node)
	else:
		node.reparent(layer, false)


func _light_radius() -> float:
	return LIGHT_RADIUS.y if _portrait else LIGHT_RADIUS.x


func _paint_shadow(shape: PaintedShape) -> void:
	UiKit.glow(
		shape.get_canvas_item(), Vector2.ZERO, SHADOW * BASE, Color(0.0, 0.0, 0.0, SHADOW_ALPHA)
	)


func _paint_lights(shape: PaintedShape) -> void:
	GateLights.draw_row(shape, Vector2.ZERO, _light_radius(), lit, light_count())
