class_name SandGo
extends SandTap
## 黒い板のくぼみに嵌まった、砂色の「いま押す1手」(「挑む」「保存する」・窓の右下・「受け取る」)。押すと、くぼみの中へ
## 面だけが沈む(GameDesign.md 9章)。押せないときは板に沈んだ色になり、理由を添える。

const TRACKING := 8.0
const NOTE_DROP := 40.0
const TITLE_BASE := 6.0
const LONE_DROP := 0.36
const LIGHTEN := 0.16
const DARKEN := 0.10
## 押したときに暗くする割合(上の端 / 下の端)。
const PRESS_DARKEN := Vector2(0.06, 0.10)
const OFF_ALPHA := 0.45
const OFF_NOTE_ALPHA := 0.9
## 沈む深さの、見えている高さに対する割合。
const DEEP := 0.12
## 面の上の縁をぼかす幅(傾くと段に見えるため)と、明るくする割合(砂色 / 板の色)。
const RIM := 1.6
const RIM_LIGHTEN := Vector2(0.45, 0.12)
## くぼみの、上の縁から落ちる影の濃さと長さ(沈みに対する割合)・壁の暗さ。
const SHADE := 0.45
const SHADE_REACH := 1.3
const WALL_DARKEN := 0.12
## くぼみの上の縁の線の太さと、板の色から砂色へ寄せる割合。
const LIP := 1.5
const LIP_WARMTH := 0.16
## 右寄せの1行を折ったときの行送り(字の大きさに対する割合)と、題との間。
const NOTE_STEP := 1.4
const NOTE_GAP := 20.0

var title := ""
var title_px := 46
## 添える1行。`note_x` が負なら題の下の中央、0以上なら右端からその幅だけ内側へ右寄せ(題に届く長さなら空きで折る)。
var note := ""
var note_px := 15
var note_x := -1.0
## 1行を下に添えるときの、面の中央から測った題と1行の足元。
var title_base := TITLE_BASE
var note_base := NOTE_DROP
var tracking := TRACKING
## 取り返せない1手。砂色の面にせず、赤い字にする。
var danger := false
## 左の辺の傾き。
var slant := 0.0
## 字を置く高さ(下の端が砂に埋まるとき)。0なら面の高さいっぱい。
var text_height := 0.0
## 押された砂。板が手前の砂に触れる画面が、1つ置いて渡す。
var sand: PlankSand:
	get:
		return _touch.sand
	set(value):
		_touch.sand = value
var _touch := SinkTouch.new(self)
var _sink := _touch.sink


func _init() -> void:
	super()
	_touch.pressing.connect(
		func() -> void: _touch.place(Rect2(global_position, size), _seen() * DEEP)
	)


func _ready() -> void:
	set_process(false)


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
	_touch.heap()
	queue_redraw()


## 隠れると、離した知らせが届かないことがある。
func _settle() -> void:
	super()
	if not is_visible_in_tree():
		_lie_flat()


func _give_up() -> void:
	super()
	_touch.cancel()


## 砂に埋まらずに見えている高さ。
func _seen() -> float:
	return text_height if text_height > 0.0 else size.y


func _draw() -> void:
	var palette := SandPalette.today()
	var left := _sink.depth_at(-1.0)
	var right := _sink.depth_at(1.0)
	var deepest := maxf(left, right)
	if deepest > 0.0:
		_draw_socket(palette, deepest)
	# 沈むと、斜めの左の辺は、くぼみの辺と平行に内側へ寄る。
	var inset := slant * maxf(left, 0.0) / size.y
	var corners := PackedVector2Array(
		[Vector2(slant, left), Vector2(size.x, right), size, Vector2(inset, size.y)]
	)
	var light := LIGHTEN * _hover * (1.0 - _press)
	var high := palette.sand_hi.lightened(light)
	var low := palette.sand_mid.lightened(light)
	if disabled or danger:
		high = palette.plate_top.lightened(light)
		low = palette.plate_top.darkened(DARKEN)
	elif _press > 0.0:
		high = high.darkened(PRESS_DARKEN.x * _press)
		low = low.darkened(PRESS_DARKEN.y * _press)
	ShapePaint.polygon(get_canvas_item(), corners, PackedColorArray([high, high, low, low]))
	_draw_rim(corners[0], corners[1], high)
	_draw_words(palette)


## 面が沈んだ跡に見える、くぼみの壁と影。
func _draw_socket(palette: SandPalette, deepest: float) -> void:
	var ci := get_canvas_item()
	var head := Vector2(slant, 0.0)
	var tail := Vector2(size.x, 0.0)
	var wall := palette.plate_low.darkened(WALL_DARKEN)
	var hole := PackedVector2Array([head, tail, size, Vector2(0.0, size.y)])
	ShapePaint.polygon(ci, hole, PackedColorArray([wall, wall, wall, wall]))
	var under := minf(deepest * SHADE_REACH, size.y)
	var foot := Vector2(slant * (1.0 - under / size.y), under)
	var band := PackedVector2Array([head, tail, Vector2(size.x, under), foot])
	var dark := Color(Color.BLACK, SHADE)
	var none := Color(Color.BLACK, 0.0)
	ShapePaint.polygon(ci, band, PackedColorArray([dark, dark, none, none]))
	draw_line(head, tail, palette.plate_top.lerp(palette.accent, LIP_WARMTH), LIP, true)


## 面の上の縁。沈むほど明るい角が見える。
func _draw_rim(from: Vector2, to: Vector2, face: Color) -> void:
	var share := clampf(absf(_sink.depth()) / maxf(_sink.deep, 1.0), 0.0, 1.0)
	if share <= 0.0:
		return
	var lighten := RIM_LIGHTEN.y if disabled or danger else RIM_LIGHTEN.x
	var shine := Color(face.lightened(lighten), share)
	var gone := Color(shine, 0.0)
	for way: float in [-1.0, 1.0]:
		var fade := Vector2(0.0, way * RIM)
		var edge := PackedVector2Array([from, to, to + fade, from + fade])
		var colors := PackedColorArray([shine, shine, gone, gone])
		ShapePaint.polygon(get_canvas_item(), edge, colors)


## 字は、面と同じ傾きで沈む。
func _draw_words(palette: SandPalette) -> void:
	var pivot := Vector2(size.x, _seen()) * 0.5
	var turn := _sink.tilt()
	draw_set_transform(pivot + Vector2(0.0, _sink.depth()) - pivot.rotated(turn), turn)
	var ink := palette.text if disabled else palette.ink
	if danger:
		ink = SandPalette.danger
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var center := Vector2((size.x + slant) * 0.5, pivot.y)
	var below := note_x < 0.0 and not note.is_empty()
	var at := center + Vector2(0.0, title_base if below else title_px * LONE_DROP)
	var title_ink := Color(ink, OFF_ALPHA) if disabled else ink
	SandText.title(self, title, at, title_px, title_ink, tracking, middle)
	var note_ink := Color(ink, OFF_NOTE_ALPHA) if disabled else ink
	if below:
		SandText.line(self, note, center + Vector2(0.0, note_base), note_px, note_ink, middle)
	elif not note.is_empty():
		var title_right := center.x + SandText.width_of(title, title_px) * 0.5
		var right := Vector2(size.x - note_x, at.y)
		var rows := SandText.lines(note, note_px, right.x - title_right - NOTE_GAP)
		right.y -= (rows.size() - 1) * note_px * NOTE_STEP
		for row in rows:
			SandText.line(self, row, right, note_px, note_ink, HORIZONTAL_ALIGNMENT_RIGHT)
			right.y += note_px * NOTE_STEP
