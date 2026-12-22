class_name SandScene
extends Control
## 地形(Architecture.md 10.24節)。空と遠くの砂丘・手前の砂の面を1枚ずつ絵に控え、画面にはその絵を貼る。
##
## 描くのは姿・色・画面の大きさが変わったときだけ。シェーダーの準備で1コマが長く止まらないよう、
## 1コマに1枚ずつ描く。手番の明るさのような色の変化は、貼った絵へ掛けるだけで済ませる(`light()`)。

const SKY_SHADER := preload("res://resources/shaders/sand/sky.gdshader")
const FRONT_SHADER := preload("res://resources/shaders/sand/front.gdshader")
## 揺れても画面の端に隙間が出ない余白。
const MARGIN := 14.0
## 手前の砂の面を、盛り上がりのぶんどれだけ上から描き始めるか。
const RISE := 44.0
## 絵に控える細かさの上限(基準解像度の何倍か)。
const MAX_SHARPNESS := 1.5
## `light()` で空を指す番号。
const SKY := -1
const DRIFTS := 12
const CRESTS := 12

## 空を描かず、砂の面だけを別の画面の上へ重ねる。
var bare := false
var _pose: SandPose
var _palette: SandPalette
## 奥から順。[0] が空、[1] からが手前の砂の面。
var _layers: Array[Layer] = []
var _waiting: Array[Layer] = []


class Layer:
	extends TextureRect
	var viewport := SubViewport.new()
	var ground := ColorRect.new()
	var paint := ShaderMaterial.new()

	func _init(shader: Shader) -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		paint.shader = shader
		ground.material = paint
		viewport.transparent_bg = true
		viewport.disable_3d = true
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.add_child(ground)
		add_child(viewport)
		texture = viewport.get_texture()

	func cover(area: Rect2, sharpness: float) -> void:
		position = area.position
		size = area.size
		viewport.size = Vector2i((area.size * sharpness).ceil())
		ground.size = Vector2(viewport.size)
		paint.set_shader_parameter(
			"box", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
		)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_process(false)
	visibility_changed.connect(_wake)
	get_tree().root.size_changed.connect(_on_window_resized)


## 姿を替える。同じ姿・同じ色なら何もしない。
func show_pose(pose: SandPose, palette: SandPalette, area: Vector2) -> void:
	if _pose == pose and _palette == palette and size == area:
		return
	_pose = pose
	_palette = palette
	size = area
	while _layers.size() > pose.fronts.size() + 1:
		_layers.pop_back().queue_free()
	while _layers.size() < pose.fronts.size() + 1:
		var layer := Layer.new(FRONT_SHADER if _layers.size() > 0 else SKY_SHADER)
		_layers.append(layer)
		add_child(layer)
	_redraw_all()


## 手前の砂の面(空は `SKY`)に掛ける色(手番の明暗)。
func light(front: int, tint: Color) -> void:
	if front + 1 < _layers.size():
		_layers[front + 1].self_modulate = tint


## 日を動かす(昇る・沈む)。動かしているあいだだけ、空を毎コマ描き直す。
func move_disc(at: Vector2, glow: float) -> void:
	var sky := _layers[0]
	sky.paint.set_shader_parameter("disc_at", at)
	sky.paint.set_shader_parameter("sky_low", _palette.sky_low.lerp(_palette.haze, glow))
	if sky not in _waiting:
		sky.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


## 空と手前の砂のあいだへ挟む(日の前に立つ器・砂に埋まる板)。
func slip_behind_front(layer: Control, front := 0) -> void:
	if layer.get_parent() != self:
		add_child(layer)
	var before := _layers[front + 1].get_index()
	if layer.get_index() > before:
		move_child(layer, before)


## 手前の砂の面の絵(揺らす・あいだへ別の層を挟むとき)。
func front_layer(front: int) -> Control:
	return _layers[front + 1]


func _redraw_all() -> void:
	if _pose == null:
		return
	var sharpness := clampf(CardView.screen_scale(), 1.0, MAX_SHARPNESS)
	_layers[0].visible = not bare
	if not bare:
		_paint_sky(_layers[0], sharpness)
	for i in _pose.fronts.size():
		_paint_front(_layers[i + 1], _pose.fronts[i], sharpness)
	_waiting = _layers.slice(1 if bare else 0)
	_wake()


func _paint_sky(layer: Layer, sharpness: float) -> void:
	layer.cover(Rect2(Vector2.ZERO, size).grow(MARGIN), sharpness)
	var values := {
		"sky_top": _palette.sky_top,
		"sky_low": _palette.sky_low.lerp(_palette.haze, _pose.glow),
		"haze": _palette.haze,
		"far_lit": _palette.far_lit,
		"far_shade": _palette.far_shade,
		"mid_lit": _palette.mid_lit,
		"mid_shade": _palette.mid_shade,
		"sand_hi": _palette.sand_hi,
		"sand_low": _palette.sand_low,
		"disc_color": _palette.disc_color,
		"disc_at": _pose.disc_at,
		"disc_r": _pose.disc_radius,
		"horizon": _pose.horizon,
		"scale": _pose.pattern_scale,
	}
	var names := ["dune_a", "dune_b", "dune_c"]
	for i in _pose.dunes.size():
		values[names[i]] = _pose.dunes[i]
	for key: String in values:
		layer.paint.set_shader_parameter(key, values[key])


func _paint_front(layer: Layer, front: SandFront, sharpness: float) -> void:
	var top := front.top - RISE * _pose.pattern_scale
	var area := Rect2(-MARGIN, top, size.x + MARGIN * 2.0, front.bottom + MARGIN - top)
	layer.cover(area, sharpness)
	var drifts := PackedVector3Array(front.drifts)
	drifts.resize(DRIFTS)
	var crest := PackedVector2Array(front.crest)
	crest.resize(CRESTS)
	var values := front_values(front, _palette, size.y, _pose.pattern_scale)
	values["drift"] = drifts
	values["slope"] = front.slope
	values["crest"] = crest
	values["crest_n"] = front.crest.size()
	for key: String in values:
		layer.paint.set_shader_parameter(key, values[key])


## 砂の面の色と模様を決める値。器の足元(`SandFoot`)も同じ値で描き、地形とつなげる。
static func front_values(
	front: SandFront, palette: SandPalette, screen_bottom: float, pattern_scale: float
) -> Dictionary:
	var colors := front.colors(palette)
	return {
		"sand_hi": colors[0],
		"sand_mid": colors[1],
		"sand_low": colors[2],
		"front_y": front.top,
		"bottom_y": screen_bottom,
		"scale": pattern_scale,
	}


func _wake() -> void:
	set_process(is_visible_in_tree() and not _waiting.is_empty())


func _process(_delta: float) -> void:
	var layer: Layer = _waiting.pop_front()
	layer.viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_wake()


func _on_window_resized() -> void:
	_redraw_all()
