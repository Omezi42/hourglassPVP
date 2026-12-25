class_name RoomPart
extends Control
## ルームマッチ画面の1つの段(入口・部屋の中)の土台。字と入口は自分に、砂の奥の板は `planks` に置く。
## 段が替わるときは、板が砂へ沈み、次の板が砂から上がる。

const SINK := 150.0
const LEAVE_SECONDS := 0.18
const RISE_SECONDS := 0.32
const RISE_DELAY := 0.12
const TEXT_DELAY := 0.24

## 画面が砂の奥へ置く。
var planks := Control.new()
## 板から払った砂。地形が動くと元の高さに取り残されるので、板と一緒に薄れる。
var sand: PlankSand
var portrait := false
var _tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0


func appear(at_once := false) -> void:
	_stop()
	_let_press(true)
	visible = true
	planks.visible = true
	if sand != null:
		sand.modulate.a = 1.0
	if at_once:
		modulate.a = 1.0
		planks.position.y = 0.0
		return
	modulate.a = 0.0
	planks.position.y = SINK
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 1.0, UiPalette.DUR_SHOW).set_delay(TEXT_DELAY)
	(
		_tween
		. tween_property(planks, "position:y", 0.0, RISE_SECONDS)
		. set_delay(RISE_DELAY)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)


func leave(at_once := false) -> void:
	_stop()
	_let_press(false)
	if at_once:
		visible = false
		planks.visible = false
		return
	_tween = create_tween().set_parallel()
	_tween.tween_property(self, "modulate:a", 0.0, LEAVE_SECONDS)
	if sand != null:
		_tween.tween_property(sand, "modulate:a", 0.0, LEAVE_SECONDS)
	_tween.tween_property(planks, "position:y", SINK, LEAVE_SECONDS).set_ease(Tween.EASE_IN)
	_tween.chain().tween_callback(leave.bind(true))


func _stop() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()


func _let_press(on: bool) -> void:
	var how := Control.MOUSE_BEHAVIOR_INHERITED if on else Control.MOUSE_BEHAVIOR_DISABLED
	mouse_behavior_recursive = how
	planks.mouse_behavior_recursive = how


static func place_slab(slab: SandSlab, area: Rect2, px: int) -> void:
	slab.position = area.position
	slab.custom_minimum_size = area.size
	slab.size = area.size
	slab.font_size = px
	slab.queue_redraw()
