class_name SinkTouch
extends RefCounted
## 押し込める面が受けた、押す・外へずらす・離すを、動き(`PlankPress`)と砂(`PlankSand`)へ伝える(Architecture.md 4.0.7節)。
## 沈んだ姿を描くのは持ち主(`SinkSlab`・`SandGo`)。

## 押される直前。面の場所が決まっていない持ち主は、ここで `place()` を呼ぶ。
signal pressing

## 砂の量と勢いの倍率が1になる深さ。
const FULL_DEEP := 14.0
const SHAKE_DOWN := 0.9
const SHAKE_POP := 2.4

var sink := PlankPress.new()
## 押された砂。画面が1つ置いて渡す。
var sand: PlankSand
## 押しているあいだだけ、押せる範囲を上下へ広げる幅。
var slack := 0.0
var _tap: SandTap
## 面の左端(画面の上)と幅。
var _left := 0.0
var _wide := 0.0
## 下端が砂に届く。
var _touching := false
## 押して離したことが決まった。
var _fired := false
var _inside := false


func _init(tap: SandTap) -> void:
	_tap = tap
	tap.button_up.connect(_on_up)
	tap.gui_input.connect(_on_input)
	tap.pressed.connect(func() -> void: _fired = true)


## 平らなときの場所(画面の上)と、沈む深さ。
func place(rect: Rect2, deep: float) -> void:
	_left = rect.position.x
	_wide = rect.size.x
	sink.deep = deep
	sink.half = _wide * 0.5
	if sand == null:
		return
	sand.zoom = deep / FULL_DEEP
	# 砂の上に置いた板は、下端が砂に埋まっていない。
	var x := rect.get_center().x
	_touching = sand.reaches(x, rect.end.y + deep) and not sand.reaches(x, rect.position.y)


## 1コマ進める。止まっていれば偽。
func advance(delta: float) -> bool:
	# 押しているあいだに押せなくなると、離した知らせが届かない。
	if _tap.disabled and sink.held:
		_let_go()
	sink.advance(delta)
	return not sink.is_still()


## 動きを止めて平らに戻す。
func settle() -> void:
	if slack > 0.0:
		_tap.reach.y = 0.0
	sink.settle()


## いまの沈みに合わせて、両脇の砂を盛り上げる。
func heap() -> void:
	if sand != null:
		sand.heap(_tap, _finger_x(), sink.share() if _touching else 0.0)


## 離す前に、押したことが取り消された。
func cancel() -> void:
	if not sink.held:
		return
	_fired = false
	_let_go()
	_tap._aim_press(0.0)


## 面の左端からの位置を、-1〜1 で。
func share_of(x: float) -> float:
	return x / sink.half - 1.0


## 押したまま外へずらすと、離す前から浮き上がる。
## 押したことをここで受けるのは、押したまま隠れた次の1回だけ `button_down` が出ないため。
func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if not _tap.disabled:
			_press_down(button.position.x)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not sink.held:
		return
	var inside := _tap._has_point(motion.position)
	sink.move(share_of(motion.position.x), inside)
	if inside != _inside:
		_inside = inside
		_tap._aim_press(float(inside))
		_tap._aim_hover(float(inside))


func _press_down(at: float) -> void:
	pressing.emit()
	_fired = false
	_inside = true
	sink.grip(share_of(at))
	if slack > 0.0:
		_tap.reach.y = slack
	if _touching:
		sand.push_out(_finger_x())
	sink.shake(-SHAKE_DOWN)
	_tap.set_process(true)


## `pressed` は `button_up` より先に出る。
func _on_up() -> void:
	_let_go()
	if not _fired:
		return
	if _touching:
		sand.shake_off(_finger_x(), _left, _wide)
	sink.shake(SHAKE_POP)


func _let_go() -> void:
	if slack > 0.0:
		_tap.reach.y = 0.0
	sink.let_go(_fired)


func _finger_x() -> float:
	return _left + (sink.finger + 1.0) * sink.half
