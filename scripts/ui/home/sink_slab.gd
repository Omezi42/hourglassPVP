class_name SinkSlab
extends SandSlab
## 砂へ押し込める板(GameDesign.md 9章 / Architecture.md 4.0.7節)。指のある側が深く沈み、離すと跳ね返って砂を払う。
## 上に立つ器は `carry()` で足し、`felt` を受けて動かす。

## 沈む深さ(`HomeLayout.press_zoom()` を掛ける)。
const PRESS_DEEP := SinkTouch.FULL_DEEP
## 傾いているあいだ、上の面の奥と手前の縁に重ねるぼかした線の、半分の太さ。細い線が段に見えるため。
const RIMS: Array[float] = [1.8, 2.0]
## 手前の線の、板の上端からの高さ。
const RIM_DROP := 0.7
## 線の色を、板の色からどれだけ砂色へ寄せるか。
const RIM_WARMTH: Array[float] = [0.10, 0.78]
## 左右と下の縁から外へ薄れる幅(内側・外側)。
const EDGE_BLUR := Vector2(0.8, 1.3)

## 押された砂。画面が1つ置いて渡す。
var sand: PlankSand:
	get:
		return _touch.sand
	set(value):
		_touch.sand = value
var _rim := Control.new()
var _touch := SinkTouch.new(self)
var _sink := _touch.sink
var _rest := Vector2.ZERO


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


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


## 平らにして `rect` へ置く。
func lay_at(rect: Rect2, zoom: float) -> void:
	_rest = rect.position
	size = rect.size
	pivot_offset = size * 0.5
	_touch.place(rect, PRESS_DEEP * zoom)
	# 沈んだ板から指が外れた扱いにしない。
	_touch.slack = _sink.deep * (1.0 + PlankPress.TILT)
	_lie_flat()
	queue_redraw()
	_rim.queue_redraw()


## 上に立つ物を足す。
func carry() -> PlankRider:
	return _sink.carry()


## 上から降ろす。
func let_off(rider: PlankRider) -> void:
	_sink.riders.erase(rider)


## 画面の横の位置 `x` に重い物が着いた。その重みで少し沈んで戻る。
func take_weight(x: float) -> void:
	_sink.take_weight(share_at(x))
	set_process(true)


## 上に立つ物の、いまの足元の沈み(下が正)。
func drop_of(rider: PlankRider) -> float:
	return lift() + _sink.drop_of(rider)


## 画面の横の位置 `x` を、板の左端から右端までを -1〜1 とした割合で返す。
func share_at(x: float) -> float:
	return _touch.share_of(x - _rest.x)


## 端が1px動くほど傾いているか(0〜1)。
func slant() -> float:
	return minf(absf(_sink.tilt()) * _sink.half, 1.0)


func _process(delta: float) -> void:
	if _touch.advance(delta):
		_lay()
	else:
		_lie_flat()


func _lie_flat() -> void:
	_touch.settle()
	set_process(false)
	_lay()


func _lay() -> void:
	position = _rest + Vector2(0.0, _sink.depth())
	rotation = _sink.tilt()
	_rim.modulate.a = slant()
	_touch.heap()
	felt.emit()


## 隠れると、離した知らせが届かないことがある。
func _settle() -> void:
	super()
	if not is_visible_in_tree():
		_lie_flat()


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
