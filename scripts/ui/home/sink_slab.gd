class_name SinkSlab
extends SandSlab
## 砂へ押し込める板(GameDesign.md 9章 / Architecture.md 4.0.7節)。指のある側が深く沈み、離すと跳ね返って砂を払う。
## 上に立つ器は `carry()` で足し、`felt` を受けて動かす。

## 沈む深さ(`HomeLayout.press_zoom()` を掛ける)。
const PRESS_DEEP := 14.0
const SHAKE_DOWN := 0.9
const SHAKE_POP := 2.4
## 傾いているあいだ、上の面の奥と手前の縁に重ねるぼかした線の、半分の太さ。細い線が段に見えるため。
const RIMS: Array[float] = [1.8, 2.0]
## 手前の線の、板の上端からの高さ。
const RIM_DROP := 0.7
## 線の色を、板の色からどれだけ砂色へ寄せるか。
const RIM_WARMTH: Array[float] = [0.10, 0.78]
## 左右と下の縁から外へ薄れる幅(内側・外側)。
const EDGE_BLUR := Vector2(0.8, 1.3)

## 押された砂。画面が1つ置いて渡す。
var sand: PlankSand
var _rim := Control.new()
var _sink := PlankPress.new()
var _rest := Vector2.ZERO
## 下端が砂に届く。
var _touching := false
## 押して離したことが決まった。
var _fired := false
var _inside := false


static func sinking(text: String, role := Kind.MAIN) -> SinkSlab:
	var slab := SinkSlab.new()
	slab.label = text
	slab.kind = role
	return slab


func _init() -> void:
	super()
	kind = Kind.MAIN
	_rim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rim.anchor_right = 1.0
	_rim.anchor_bottom = 1.0
	_rim.draw.connect(_draw_rim)
	add_child(_rim)
	felt.connect(func() -> void: _rim.position.y = lift())
	button_up.connect(_on_up)
	gui_input.connect(_on_input)
	pressed.connect(func() -> void: _fired = true)


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


## 平らにして `rect` へ置く。
func lay_at(rect: Rect2, zoom: float) -> void:
	_rest = rect.position
	size = rect.size
	pivot_offset = size * 0.5
	_sink.deep = PRESS_DEEP * zoom
	_sink.half = size.x * 0.5
	if sand != null:
		sand.zoom = zoom
		# 砂の上に置いた板は、下端が砂に埋まっていない。
		var x := rect.get_center().x
		_touching = (
			sand.reaches(x, rect.end.y + _sink.deep) and not sand.reaches(x, rect.position.y)
		)
	_lie_flat()
	queue_redraw()
	_rim.queue_redraw()


## 上に立つ物を足す。
func carry() -> PlankRider:
	return _sink.carry()


## 上に立つ物の、いまの足元の沈み(下が正)。
func drop_of(rider: PlankRider) -> float:
	return lift() + _sink.drop_of(rider)


## 画面の横の位置 `x` を、板の左端から右端までを -1〜1 とした割合で返す。
func share_at(x: float) -> float:
	return _share_of(x - _rest.x)


## 端が1px動くほど傾いているか(0〜1)。
func slant() -> float:
	return minf(absf(_sink.tilt()) * _sink.half, 1.0)


func _process(delta: float) -> void:
	# 押しているあいだに押せなくなると、離した知らせが届かない。
	if disabled and _sink.held:
		_let_go()
	_sink.advance(delta)
	if _sink.is_still():
		_lie_flat()
		return
	_lay()


func _lie_flat() -> void:
	_sink.settle()
	set_process(false)
	_lay()


func _lay() -> void:
	position = _rest + Vector2(0.0, _sink.depth())
	rotation = _sink.tilt()
	_rim.modulate.a = slant()
	if sand != null:
		sand.heap(self, _finger_x(), _sink.share() if _touching else 0.0)
	felt.emit()


func _press_down(at: float) -> void:
	_fired = false
	_inside = true
	_sink.grip(_share_of(at))
	reach.y = _sink.deep * (1.0 + PlankPress.TILT)
	if _touching:
		sand.push_out(_finger_x())
	_sink.shake(-SHAKE_DOWN)
	set_process(true)


## 押したまま外へずらすと、離す前から浮き上がる。
## 押したことをここで受けるのは、押したまま隠れた次の1回だけ `button_down` が出ないため。
func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if not disabled:
			_press_down(button.position.x)
		return
	var motion := event as InputEventMouseMotion
	if motion == null or not _sink.held:
		return
	var inside := _has_point(motion.position)
	_sink.move(_share_of(motion.position.x), inside)
	if inside != _inside:
		_inside = inside
		_aim_press(float(inside))
		_aim_hover(float(inside))


## `pressed` は `button_up` より先に出る。
func _on_up() -> void:
	_let_go()
	if not _fired:
		return
	if _touching:
		sand.shake_off(_finger_x(), _rest.x, size.x)
	_sink.shake(SHAKE_POP)


func _let_go() -> void:
	reach.y = 0.0
	_sink.let_go(_fired)


## 隠れると、離した知らせが届かないことがある。
func _settle() -> void:
	super()
	if not is_visible_in_tree():
		reach.y = 0.0
		_lie_flat()


## 板の左端からの位置を、-1〜1 で。
func _share_of(x: float) -> float:
	return x / _sink.half - 1.0


func _finger_x() -> float:
	return _rest.x + (_sink.finger + 1.0) * _sink.half


func _draw_rim() -> void:
	var palette := SandPalette.today()
	var heights: Array[float] = [-(MAIN_LIP if kind == Kind.MAIN else LIP), RIM_DROP]
	for i in RIMS.size():
		var y := heights[i]
		var inset := -y * LIP_INSET if y < 0.0 else 0.0
		var color := palette.plate_top.lerp(palette.accent, RIM_WARMTH[i])
		var from := Vector2(inset, y)
		var to := Vector2(size.x - inset, y)
		for way: float in [-1.0, 1.0]:
			_blur(from, to, Vector2(0.0, way * RIMS[i]), color, color)
	var low := palette.plate_low
	var foot := Vector2(0.0, size.y)
	_blur_edge(Vector2.ZERO, foot, Vector2.LEFT, palette.plate_hi, low)
	_blur_edge(Vector2(size.x, 0.0), size, Vector2.RIGHT, palette.plate_hi, low)
	_blur_edge(foot, size, Vector2.DOWN, low, low)


func _blur_edge(from: Vector2, to: Vector2, out: Vector2, head: Color, tail: Color) -> void:
	var inner := out * EDGE_BLUR.x
	_blur(from - inner, to - inner, inner + out * EDGE_BLUR.y, head, tail)


## `from` から `to` までの線を、`fade` だけ離れた所へ向けて薄くする。
func _blur(from: Vector2, to: Vector2, fade: Vector2, head: Color, tail: Color) -> void:
	var points := PackedVector2Array([from, to, to + fade, from + fade])
	var colors := PackedColorArray([head, tail, Color(tail, 0.0), Color(head, 0.0)])
	ShapePaint.polygon(_rim.get_canvas_item(), points, colors)
