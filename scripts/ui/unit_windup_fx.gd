class_name UnitWindupFx
extends Node2D
## 駒から出る効果の溜め(GameDesign.md 9章「駒から出る効果は、飛ぶ前に溜めを置く」)。
## 器が砂へ少し沈んで膨らみ、その上に砂の影が起き上がる。続けて発動するとき、どの駒から出たかを読ませるため。
## 起き上がりきった所から `EmblemStrikeFx` の影(またはカードの演出)が続きを始める。

const DURATION := 0.18
## 影が起き上がる高さと、起き上がりきったときの傾き。
const LIFT := 56.0
const LEAN := EmblemStrikeFx.LEAN_FROM
const START_SCALE := 0.5
const SWELL := Vector2(0.05, -0.07)
const GRAINS := 24
const SHADOW_Z := 21

var _view: CardView


## 溜めを始める。`time_rate` はカードの演出の短縮版の割合。溜めが終わる秒を返す。
## `with_shadow` を外すと器の動きと砂だけになる(`SandMove` は砂がそのまま像になるため、影を重ねない)。
static func play(view: CardView, time_rate := 1.0, with_shadow := true) -> float:
	if view == null or view.card == null:
		return 0.0
	var fx := UnitWindupFx.new()
	fx._view = view
	view.add_child(fx)
	fx._start(DURATION * time_rate, with_shadow)
	return DURATION * time_rate


## 影が起き上がりきる位置(画面の上)。`body` は器の胴のまん中。
static func top_of(view: CardView, body: Vector2) -> Vector2:
	return body - Vector2(0.0, LIFT * view.base_scale)


func _start(seconds: float, with_shadow: bool) -> void:
	z_index = SHADOW_Z
	var shadow := CardUnitFx.shadow_of(_view.card, EmblemStrikeFx.SHADOW_SIDE)
	position = Vector2(_view.size.x * 0.5, CardView.FOOT_Y - CardView.BOARD_ART_SIDE * 0.5)
	add_child(shadow)
	shadow.visible = with_shadow
	var full := shadow.scale
	var how := _view.motion.dust(GRAINS, Vector2(30, 3), Vector2(0, -160))
	if how != null:
		how.spread = Vector2(140, 80)
		how.life = 0.35
		how.floor_y = _view.motion.foot().y
		_view.stage.grains.burst(_view.motion.foot(), how)
	var tween := create_tween()
	tween.tween_method(_set_k.bind(shadow, full), 0.0, 1.0, seconds)
	tween.tween_callback(_finish)


func _set_k(k: float, shadow: Sprite2D, full: Vector2) -> void:
	var up := smoothstep(0.0, 1.0, k)
	shadow.position = Vector2(0.0, -LIFT * up)
	shadow.scale = full * lerpf(START_SCALE, 1.0, up)
	shadow.modulate.a = k
	shadow.rotation = LEAN * k
	_view.art_layer.stretch = Vector2.ONE + SWELL * sin(k * PI)


func _finish() -> void:
	_view.art_layer.stretch = Vector2.ONE
	queue_free()
