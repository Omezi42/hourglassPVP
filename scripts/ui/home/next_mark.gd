class_name NextMark
extends Node2D
## 次にやってほしい入口1つに付ける「つぎはここ」(GameDesign.md 18章)。入口の上の縁を砂色の光でゆっくり脈打たせ、
## 右上に砂色の札を添える。形は1度だけ描き、脈は濃さだけを動かす。

const TEXT := "つぎはここ"
const PERIOD := 1.6
const PULSE_MIN := 0.25
const EDGE_HEIGHT := 9.0
const EDGE_LINE := 2.5
const FLAG_HALF := 0.92
const FLAG_TIP := 0.8
const BASELINE := 0.36

## 縁の光の濃さ。入口が傾いているあいだは、細い線が段になって見えるので消しておく。
var edge_shown := 1.0
var _edge := PaintedShape.new(_paint_edge)
var _flag := PaintedShape.new(_paint_flag)
var _length := 0.0
var _px := UiPalette.T_SMALL
var _points_left := false


func _init() -> void:
	add_child(_edge)
	add_child(_flag)
	visible = false


func _process(_delta: float) -> void:
	var beat := (sin(Time.get_ticks_msec() * 0.001 * TAU / PERIOD) + 1.0) * 0.5
	_edge.modulate.a = lerpf(PULSE_MIN, 1.0, beat) * edge_shown


## `from` は上の縁の左端、`length` は縁の長さ。`flag` は札の先(`to_left` のとき)か、札の右下の角。
func hang(from: Vector2, length: float, flag: Vector2, px: int, to_left := false) -> void:
	_edge.position = from
	_flag.position = flag
	_length = length
	_px = px
	_points_left = to_left
	_edge.repaint()
	_flag.repaint()
	visible = true


func take_down() -> void:
	visible = false


func _paint_edge(shape: PaintedShape) -> void:
	var color := SandPalette.today().accent
	var ci := shape.get_canvas_item()
	var clear := Color(color, 0.0)
	(
		ShapePaint
		. polygon(
			ci,
			PackedVector2Array(
				[
					Vector2(0.0, -EDGE_HEIGHT),
					Vector2(_length, -EDGE_HEIGHT),
					Vector2(_length, 0.0),
					Vector2.ZERO,
				]
			),
			PackedColorArray([clear, clear, Color(color, 0.55), Color(color, 0.55)])
		)
	)
	shape.draw_rect(Rect2(0.0, -EDGE_LINE * 0.5, _length, EDGE_LINE), color)


func _paint_flag(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var half := _px * FLAG_HALF
	var width := SandText.width_of(TEXT, _px) + _px
	var at := Vector2(_px * FLAG_TIP, 0.0) if _points_left else Vector2(-width, -half)
	var points := PackedVector2Array(
		[
			at + Vector2(0.0, -half),
			at + Vector2(width, -half),
			at + Vector2(width, half),
			at + Vector2(0.0, half),
		]
	)
	if _points_left:
		points.append(Vector2.ZERO)
	var stops := [[0.0, palette.sand_hi], [1.0, palette.sand_mid]]
	UiKit.vgrad(shape.get_canvas_item(), points, stops, true)
	SandText.line(shape, TEXT, at + Vector2(_px * 0.5, _px * BASELINE), _px, palette.ink)
