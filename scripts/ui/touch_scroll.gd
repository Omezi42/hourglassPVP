class_name TouchScroll
extends RefCounted
## `ScrollContainer` を、中身のどこをつかんでも指で動かせるようにする(GameDesign.md 9章「タッチでの操作」)。
## 離した後の流れ・端の重さ・マウスのホイールもここで動かす。
##
## 素の `ScrollContainer` へ届くのは、ボタンやカードが受け取らなかった入力(すき間を押したとき)だけ。
## そこで中身の `Control` 全部の `gui_input` へ後付けで見張りを掛ける。シグナルは各 `Control` 自身の処理より
## 先に呼ばれるため、スクロールした指を離したときの「押した」をここで握りつぶせる。
## 1つのScrollContainerにつき1個作り、ScrollContainerのメタに持たせて寿命を合わせる。

## 端の先へ出ている長さが変わった。中身を画面の座標で描いている一覧が、合わせてずらす。
signal stretched(over: float)

enum Mode { REST, HELD, GLIDE, CHASE }

## 指がこれだけ動くまではタップのぶれとして扱い、スクロールを始めない(Godotのドラッグ開始と同じ値)。
const DEADZONE := 10.0
## 離す直前にこれより長く止まっていたら流さない。
const STALE_SECONDS := 0.1
## 流れが弱まる速さ(1秒あたり)・止まったと見なす速さ・上限(1秒あたりの画素)。
const SLOWING := 2.1
const STILL := 16.0
const FASTEST := 5200.0
## 流れている間の短い払いは、前の勢いをこの割合で足す。
const ADD := 0.75
const ADD_SECONDS := 0.22
## これより速く流れているのを止めた指は、下の物を押した扱いにしない。
const CATCH := 90.0
## 端の先へ出られる長さと、引き始めの重さ。
const ROOM := 130.0
const PULL := 0.5
## 端の先から戻る速さと、流れて端へ着いたときに残す勢い。
const RETURN := 22.0
const ENTER := 0.45
const FLAT := 0.4
## ホイールの1目盛り(見えている長さに対する比。`ScrollContainer` と同じ)と、追い付く速さ・端に当たった勢い。
const NOTCH := 0.125
const CHASING := 16.0
const BUMP := 620.0
const META_KEY := &"touch_scroll"

## いま指が一覧の上に置かれているか。ドラッグで運べる札が「縦の動きはスクロールに譲る」判断に使う。
static var _touching := false
static var _sending := false

var _scroll: ScrollContainer
var _tracking := false
var _begun_frame := -1
var _accum := Vector2.ZERO
## 遊びを超えた時点で決めた向き(RIGHT / DOWN)。ZEROはまだ遊びの内。
var _axis := Vector2.ZERO
var _scrolled := false
var _caught := false
## 動かしている軸と、その軸の位置・速さ・端の先へ出ている長さ。
var _mode := Mode.REST
var _way := Vector2.DOWN
var _pos := 0.0
var _speed := 0.0
var _over := 0.0
## 端の先へ引いた長さ(重さを掛ける前)。
var _pulled := 0.0
var _goal := 0.0
var _before := 0.0
var _finger_speed := 0.0
var _since_begin := 0.0
var _since_move := 0.0
## `ScrollContainer` が決めた中身の置き場所。
var _base := Vector2.ZERO
## 最後に自分が置いた位置。違っていれば、ほかの誰かが動かしている。
var _laid := 0


## 生成した(または `.tscn` から取り出した)ScrollContainerへ1回だけ呼ぶ。
static func enable(scroll: ScrollContainer) -> TouchScroll:
	var touch := TouchScroll.new()
	touch._scroll = scroll
	scroll.set_meta(META_KEY, touch)
	scroll.tree_entered.connect(touch._watch_tree)
	scroll.tree_exiting.connect(touch._unwatch_tree)
	scroll.sort_children.connect(touch._on_sorted)
	if scroll.is_inside_tree():
		touch._watch_tree()
		touch._wire_subtree(scroll)
	return touch


static func is_touching() -> bool:
	return _touching


## 指が一覧を送っている最中か。
static func is_sending() -> bool:
	return _touching and _sending


func _watch_tree() -> void:
	var tree := _scroll.get_tree()
	if not tree.node_added.is_connected(_on_node_added):
		tree.node_added.connect(_on_node_added)


func _unwatch_tree() -> void:
	_halt()
	var tree := _scroll.get_tree()
	if tree.node_added.is_connected(_on_node_added):
		tree.node_added.disconnect(_on_node_added)


func _wire_subtree(node: Node) -> void:
	_on_node_added(node)
	for child in node.get_children():
		_wire_subtree(child)


func _on_node_added(node: Node) -> void:
	if not node is Control or not _owns(node):
		return
	var watcher := _on_gui_input.bind(node)
	if not (node as Control).gui_input.is_connected(watcher):
		(node as Control).gui_input.connect(watcher)


func _owns(node: Node) -> bool:
	return node == _scroll or _scroll.is_ancestor_of(node)


func _on_gui_input(event: InputEvent, control: Control) -> void:
	if not _owns(control):
		return
	if event is InputEventScreenTouch and event.index == 0:
		if event.pressed:
			_begin()
		else:
			_end(control)
	elif event is InputEventScreenDrag and event.index == 0:
		if _tracking:
			_drag(event, control)
		control.accept_event()
	elif event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		_guard_press(event as InputEventMouseButton, control)
	elif event is InputEventMouseButton:
		_on_wheel(event, control)


## タッチから作られたマウス。スクロールした指の「離した」と、流れを止めた指の「押した」は、押した扱いにしない。
## ただしボタンへの「離した」は渡す(押したことは送り始めに取り消してあり、渡さないと次の1回だけ `button_down` が出ない)。
## すき間を押したときはScrollContainer自身の指スクロールとも二重に動くため止める。
func _guard_press(button: InputEventMouseButton, control: Control) -> void:
	var stops := button != null and button.pressed and (_caught or _is_flowing())
	var sent := button != null and not button.pressed and _scrolled
	if control == _scroll or stops or (sent and not control is BaseButton):
		control.accept_event()


func _is_flowing() -> bool:
	return _mode == Mode.GLIDE and (absf(_speed) > CATCH or absf(_over) > 1.0)


# --- 指 -----------------------------------------------------------------


func _begin() -> void:
	# 同じ指が、器とその親の両方から届く。
	if _tracking and _begun_frame == Engine.get_process_frames():
		return
	_begun_frame = Engine.get_process_frames()
	_caught = _is_flowing()
	_before = _speed if _mode == Mode.GLIDE else 0.0
	_touching = true
	_tracking = true
	_accum = Vector2.ZERO
	_axis = _way if _caught else Vector2.ZERO
	_scrolled = _caught
	_sending = _caught
	_finger_speed = 0.0
	_since_begin = 0.0
	_since_move = 0.0
	if _caught:
		_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
		_speed = 0.0
		_pulled = _unweigh(_over)
	else:
		_halt()
	_run(Mode.HELD)


func _drag(event: InputEventScreenDrag, control: Control) -> void:
	_since_move = 0.0
	if _axis != Vector2.ZERO:
		if _scrolled:
			_finger_speed = -event.velocity.dot(_axis)
			_pull(-event.relative.dot(_axis))
		return
	_accum += event.relative
	if _accum.length() < DEADZONE:
		return
	_axis = Vector2.RIGHT if absf(_accum.x) > absf(_accum.y) else Vector2.DOWN
	if not _can_scroll(_axis) or not _leads(control, _axis, -_accum.dot(_axis)):
		return
	_scrolled = true
	_sending = true
	_finger_speed = -event.velocity.dot(_axis)
	# ボタンの押し込みを解く(BaseButton と ClickArea がこの通知で取り消す)。
	_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	_take(_axis)
	_pull(-_accum.dot(_axis))


func _end(control: Control) -> void:
	_touching = false
	_tracking = false
	_sending = false
	_caught = false
	if not _scrolled:
		_halt()
		return
	control.accept_event()
	_scroll.propagate_notification(Control.NOTIFICATION_SCROLL_END)
	_speed = 0.0
	if _since_move <= STALE_SECONDS and is_zero_approx(_over):
		_speed = _finger_speed
		if _since_begin < ADD_SECONDS and signf(_before) == signf(_speed):
			_speed += _before * ADD
		_speed = clampf(_speed, -FASTEST, FASTEST)
	_run(Mode.GLIDE)


func _can_scroll(axis: Vector2) -> bool:
	var mode := _scroll.horizontal_scroll_mode if axis.x != 0.0 else _scroll.vertical_scroll_mode
	return mode != ScrollContainer.SCROLL_MODE_DISABLED


## 一覧の中に一覧があるとき、動くのは1つだけ。内側から順に、`by` の向きへまだ送れるもの。
## どれも送れなければ、いちばん内側(端の先へ引く手応えを返す)。
func _leads(control: Control, axis: Vector2, by: float) -> bool:
	var innermost: TouchScroll = null
	var node: Node = control
	while node != null:
		var touch: TouchScroll = node.get_meta(META_KEY) if node.has_meta(META_KEY) else null
		if touch != null and touch._can_scroll(axis):
			if touch._has_room(axis, by):
				return touch == self
			if innermost == null or innermost._limit_of(axis) <= 0.0:
				innermost = touch
		node = node.get_parent()
	return innermost == self


func _has_room(axis: Vector2, by: float) -> bool:
	var at := float(_scroll.scroll_horizontal if axis.x != 0.0 else _scroll.scroll_vertical)
	if _mode == Mode.CHASE and _way == axis:
		at = _goal
	return at < _limit_of(axis) - 0.5 if by > 0.0 else at > 0.5


## 指の動きだけ送る。端の先では重くなり、戻すときは先に引いたぶんから使い切る。
func _pull(by: float) -> void:
	if not is_zero_approx(_pulled):
		var next := _pulled + by
		if signf(next) == signf(_pulled):
			_pulled = next
			_over = _weigh(_pulled)
			_lay()
			return
		by = next
		_pulled = 0.0
	var to := _pos + by
	_pos = clampf(to, 0.0, _limit())
	_pulled = to - _pos if _limit() > 0.0 else 0.0
	_over = _weigh(_pulled)
	_lay()


static func _weigh(pulled: float) -> float:
	return signf(pulled) * ROOM * (1.0 - 1.0 / (absf(pulled) * PULL / ROOM + 1.0))


static func _unweigh(over: float) -> float:
	var rate := minf(absf(over) / ROOM, 0.95)
	return signf(over) * ROOM / PULL * (1.0 / (1.0 - rate) - 1.0)


# --- ホイール -----------------------------------------------------------


func _on_wheel(button: InputEventMouseButton, control: Control) -> void:
	var turn := 0.0
	if button.button_index == MOUSE_BUTTON_WHEEL_DOWN:
		turn = 1.0
	elif button.button_index == MOUSE_BUTTON_WHEEL_UP:
		turn = -1.0
	if is_zero_approx(turn):
		return
	var axis := _wheel_axis(button.shift_pressed)
	if axis == Vector2.ZERO or not _leads(control, axis, turn):
		return
	control.accept_event()
	if button.pressed and not _tracking:
		_notch(axis, turn * (button.factor if button.factor > 0.0 else 1.0))


## 縦を先に見る(`ScrollContainer` と同じ)。送れる軸が無ければ ZERO。
func _wheel_axis(sideways: bool) -> Vector2:
	var axes: Array[Vector2] = [Vector2.DOWN, Vector2.RIGHT]
	if sideways:
		axes.reverse()
	for axis in axes:
		if _can_scroll(axis) and _limit_of(axis) > 0.0:
			return axis
	return Vector2.ZERO


func _notch(axis: Vector2, turn: float) -> void:
	if _mode != Mode.CHASE or _way != axis:
		_halt()
		_take(axis)
		_goal = _pos
	var to := _goal + turn * _length() * NOTCH
	_goal = clampf(to, 0.0, _limit())
	if is_equal_approx(_goal, _pos) and not is_equal_approx(to, _goal):
		_speed = signf(turn) * BUMP
		_run(Mode.GLIDE)
	else:
		_run(Mode.CHASE)


# --- 動き ---------------------------------------------------------------


func _run(mode: Mode) -> void:
	_mode = mode
	if not _scroll.is_inside_tree():
		_mode = Mode.REST
		return
	var tree := _scroll.get_tree()
	if not tree.process_frame.is_connected(_tick):
		tree.process_frame.connect(_tick)


## その場で止める。端の先へ出ていたら、端へ戻す。
func _halt() -> void:
	_mode = Mode.REST
	_speed = 0.0
	_pulled = 0.0
	if not is_zero_approx(_over):
		_over = 0.0
		_shift()
		stretched.emit(0.0)
	if _scroll.is_inside_tree() and _scroll.get_tree().process_frame.is_connected(_tick):
		_scroll.get_tree().process_frame.disconnect(_tick)


func _take(axis: Vector2) -> void:
	_way = axis
	_laid = _offset()
	_pos = _laid
	_speed = 0.0


func _tick() -> void:
	var delta := _scroll.get_process_delta_time()
	_since_begin += delta
	_since_move += delta
	if _mode == Mode.HELD:
		return
	if _offset() != _laid:
		_halt()
		return
	if _mode == Mode.CHASE:
		_pos = lerpf(_pos, _goal, 1.0 - exp(-delta * CHASING))
		if absf(_pos - _goal) < 0.5:
			_pos = _goal
	elif is_zero_approx(_over):
		_glide(delta)
	else:
		_return(delta)
	_lay()
	if _is_done():
		_halt()


func _is_done() -> bool:
	if _mode == Mode.CHASE:
		return is_equal_approx(_pos, _goal)
	return is_zero_approx(_over) and absf(_speed) < STILL


func _glide(delta: float) -> void:
	var rest := exp(-SLOWING * delta)
	var to := _pos + _speed * (1.0 - rest) / SLOWING
	_speed *= rest
	_pos = clampf(to, 0.0, _limit())
	if is_equal_approx(to, _pos):
		return
	if _limit() <= 0.0:
		_speed = 0.0
		return
	_over = to - _pos
	_speed *= ENTER


## 端へ戻る。行き過ぎない強さのばね。
func _return(delta: float) -> void:
	var side := signf(_over)
	var push := _speed + RETURN * _over
	var rest := exp(-RETURN * delta)
	_over = (_over + push * delta) * rest
	_speed = (_speed - RETURN * push * delta) * rest
	if signf(_over) != side or (absf(_over) < FLAT and absf(_speed) < STILL):
		_over = 0.0
		_speed = 0.0
	_pulled = _unweigh(_over)


func _lay() -> void:
	var whole := roundi(_pos)
	if _way.x != 0.0:
		_scroll.scroll_horizontal = whole
	else:
		_scroll.scroll_vertical = whole
	_laid = _offset()
	_shift()
	stretched.emit(_over)


## 並べ直しが済んだ。中身の置き場所を控え、端の先へ出ているぶんを掛け直す。
func _on_sorted() -> void:
	var content := _content()
	if content != null:
		_base = content.position
		_shift()


## 端の先へ出ているぶん、中身をずらす。
func _shift() -> void:
	var content := _content()
	if content != null:
		content.position = _base - _way * _over


func _content() -> Control:
	return _scroll.get_child(0) as Control if _scroll.get_child_count() > 0 else null


func _offset() -> int:
	return _scroll.scroll_horizontal if _way.x != 0.0 else _scroll.scroll_vertical


func _length() -> float:
	return _scroll.size.dot(_way)


func _limit() -> float:
	return _limit_of(_way)


func _limit_of(axis: Vector2) -> float:
	var bar: ScrollBar = _scroll.get_h_scroll_bar() if axis.x != 0.0 else _scroll.get_v_scroll_bar()
	return maxf(bar.max_value - bar.page, 0.0)
