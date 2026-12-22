class_name SandStrata
extends Control
## 砂の地層の絵2枚(Architecture.md 10.24節)。自分の側の明るい砂と、相手の側の冷えた砂。
## 上の縁が尾根になった絵を1度だけ描き、対局ログの区画が必要な高さだけ切り出して貼る。

## 尾根のうねりが収まる、上の縁の余白。
const RIDGE := 26.0
## 砂の色が下へ向かって深くなりきるまでの長さ。
const DEPTH := 420.0
## 尾根の盛り上がり(x=幅に対する位置 / y=高さ / z=幅)。
const DRIFT := Vector3(0.24, 7.0, 190.0)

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
