class_name TutorialPassage
extends RefCounted
## 誘導対局の、次の盤面への移り変わり(GameDesign.md 18章)。残った駒を砂へ沈め、砂丘を左へ流し、
## 流れの半ばで盤面を組み替えて、着いたら次の駒を砂から立てる。画面は覆わない。
##
## すなえると手番の板は動かさない。盤面ごとに替わる字と部品だけを、薄れさせてから出し直す。

const SINK_SECONDS := 0.34
const FLOW_SECONDS := 0.7
const STAND_GAP := 0.1
const SHOW_SECONDS := 0.2

var _screen: Control
var _tween: Tween
var _moving := false


func _init(screen: Control) -> void:
	_screen = screen


## `swap` は流れの半ばで盤面を組み替え、`arrived` は次の駒が立ち始めたところで呼ぶ。
func go(swap: Callable, arrived: Callable) -> void:
	_restart()
	_moving = true
	for view in _views():
		if view.stands():
			_screen._stage.puff(view.motion.foot())
			view.stats.tuck()
	_tween.tween_method(_sink, 0.0, 1.0, SINK_SECONDS)
	_tween.tween_callback(_flow.bind(swap, arrived))


## 途中でやめて、動かしたものを元へ戻す。
func stop() -> void:
	if not _moving:
		return
	_moving = false
	_tween.kill()
	_screen._stage.stop_flow()
	_fade(1.0)


func _flow(swap: Callable, arrived: Callable) -> void:
	_screen._stage.flow(FLOW_SECONDS, _change_board.bind(swap), _arrive.bind(arrived))


## 次の駒は、着くまで砂の中で待たせる。
func _change_board(swap: Callable) -> void:
	swap.call()
	_fade(0.0)
	var wait := FLOW_SECONDS * 0.5
	for view in _views():
		if view.unit == null:
			continue
		view.motion.play_land(CardUnitFx.weight_for_cost(view.card.cost), 1.0, wait)
		view.stats.hide()
		wait += STAND_GAP


func _arrive(arrived: Callable) -> void:
	_restart()
	_tween.tween_method(_fade, 0.0, 1.0, SHOW_SECONDS)
	_tween.tween_callback(func() -> void: _moving = false)
	arrived.call()


func _sink(k: float) -> void:
	for view in _views():
		if view.stands():
			view.art_layer.rise = 1.0 - k * k
			view.feet.grow(1.0 - k)
			view.feet.layer.queue_redraw()
	_fade(1.0 - k)


## 駒の名前と、盤面ごとに替わる部品の濃さ。
func _fade(alpha: float) -> void:
	for view in _views():
		view.fade_labels(alpha)
	for part: CanvasItem in [
		_screen._foe_bar, _screen._end_turn_button, _screen._flip_right.mark, _screen._hand
	]:
		part.modulate.a = alpha


func _views() -> Array[CardView]:
	return _screen._foe_slots + _screen._own_slots


func _restart() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = _screen.create_tween()
