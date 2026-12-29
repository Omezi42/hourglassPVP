class_name SandStrata
extends Control
## 砂の地層の絵2枚(Architecture.md 10.24節)。自分の側の明るい砂と、相手の側の冷えた砂。
## 上の縁が尾根になった絵を1度だけ描き、対局ログの1ターンが必要な高さだけ切り出して貼る。

## 尾根のうねりが収まる、上の縁の余白。
const RIDGE := 26.0
## 砂の色が下へ向かって深くなりきるまでの長さ。
const DEPTH := 420.0
## 尾根の盛り上がり(x=幅に対する位置 / y=高さ / z=幅)。
const DRIFT := Vector3(0.24, 7.0, 190.0)
## 小さな砂の山(`mound()`)。長さは載せる器の高さに対する比で、横の半分・盛り上がり・そのうねり・足元より下。
const MOUND_HALF := 0.72
const MOUND_TALL := 0.19
const MOUND_WAVE := 0.03
const MOUND_WAVES := 11.0
const MOUND_DEEP := 0.34
const MOUND_SINK := 3.0
const MOUND_STEPS := 28
## 山の稜線の光。両端は砂へ消えるように、この数だけ残して引く。
const MOUND_LIT := 1.4
const MOUND_LIT_ALPHA := 0.8
const MOUND_LIT_TRIM := 3

var _warm := SandScene.Layer.new(SandScene.FRONT_SHADER)
var _cold := SandScene.Layer.new(SandScene.FRONT_SHADER)
var _tile := Vector2.ZERO
var _scale := 1.0


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_warm)
	add_child(_cold)


## `tile` は切り出す元の大きさ(ログの幅と、見えている高さ)。同じ大きさなら描き直さない。
func prepare(tile: Vector2, pattern_scale: float) -> void:
	if _tile == tile and _scale == pattern_scale:
		return
	_tile = tile
	_scale = pattern_scale
	_paint(_warm, SandFront.Tone.WARM)
	_paint(_cold, SandFront.Tone.COLD)


func _paint(layer: SandScene.Layer, tone: SandFront.Tone) -> void:
	var front := SandFront.new()
	front.tone = tone
	front.top = RIDGE * _scale
	layer.cover(
		Rect2(Vector2.ZERO, _tile),
		clampf(ScreenOrientation.pixel_scale(), 1.0, SandScene.MAX_SHARPNESS)
	)
	var values := SandScene.front_values(
		front, SandPalette.today(), front.top + DEPTH * _scale, _scale
	)
	var drifts := PackedVector3Array(
		[Vector3(DRIFT.x * _tile.x, DRIFT.y * _scale, DRIFT.z * _scale)]
	)
	drifts.resize(SandScene.DRIFTS)
	values["drift"] = drifts
	# 字の下に敷くので、砂のきらめきは消す。
	values["spark"] = 0.0
	for key: String in values:
		layer.paint.set_shader_parameter(key, values[key])
	layer.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## `canvas` の左上から、切り出す元の幅いっぱい・高さ `height` に地層を敷く(スクロールの棒の下まで続く)。
## `flipped` で左右を返し、続く層の尾根をずらす。
func lay(canvas: Control, height: float, warm: bool, flipped: bool) -> void:
	var ridge := RIDGE * _scale
	# 下に続く層の尾根のくぼみから背面が覗かないよう、縁の余白ぶん下へも伸ばす。
	var rect := Rect2(0.0, -ridge, _tile.x, height + ridge * 2.0)
	var texture := (_warm if warm else _cold).texture
	var pixels := texture.get_size()
	var source := Rect2(0.0, 0.0, pixels.x, pixels.y * minf(rect.size.y / _tile.y, 1.0))
	if flipped:
		canvas.draw_set_transform(Vector2(_tile.x, 0.0), 0.0, Vector2(-1.0, 1.0))
	canvas.draw_texture_rect_region(texture, rect, source)
	canvas.draw_set_transform(Vector2.ZERO)


## 倒れた器の下半分へかぶせる、小さな砂の山。`shape` の原点が山の足元の中央で、地層の中では `at` にあたる。
## `height` は載っている地層の高さ。同じ絵を同じ位置から切り出すので、まわりの砂と模様が続く。
func mound(
	shape: CanvasItem, at: Vector2, tall: float, height: float, warm: bool, flipped: bool
) -> void:
	var ridge := RIDGE * _scale
	var deep := maxf(_tile.y, height + ridge * 2.0)
	var uv := func(point: Vector2) -> Vector2:
		var across := (point.x + at.x) / _tile.x
		return Vector2(1.0 - across if flipped else across, (point.y + at.y + ridge) / deep)
	var crest := PackedVector2Array()
	for i in MOUND_STEPS + 1:
		var t := i / float(MOUND_STEPS)
		var swell := MOUND_TALL + MOUND_WAVE * sin(t * MOUND_WAVES + at.x)
		var rise := pow(sin(t * PI), 1.5) * swell * tall
		crest.append(Vector2(lerpf(-MOUND_HALF, MOUND_HALF, t) * tall, MOUND_SINK - rise))
	var texture := (_warm if warm else _cold).texture.get_rid()
	var white := PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE])
	var foot := MOUND_DEEP * tall
	for i in MOUND_STEPS:
		var a := crest[i]
		var b := crest[i + 1]
		var quad := PackedVector2Array([a, b, Vector2(b.x, foot), Vector2(a.x, foot)])
		var uvs := PackedVector2Array()
		for point in quad:
			uvs.append(uv.call(point))
		RenderingServer.canvas_item_add_primitive(
			shape.get_canvas_item(), quad, white, uvs, texture
		)
	var palette := SandPalette.today()
	var lit := Color(palette.sand_hi if warm else palette.cold[0], MOUND_LIT_ALPHA)
	var line := crest.slice(MOUND_LIT_TRIM, crest.size() - MOUND_LIT_TRIM)
	ShapePaint.polyline(shape.get_canvas_item(), line, lit, MOUND_LIT * _scale, true)
