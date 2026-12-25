class_name SandScene
extends Control
## 地形(Architecture.md 10.24節)。空と遠くの砂丘・手前の砂の面を1枚ずつ絵に控え、画面にはその絵を貼る。
##
## 描くのは姿・色・画面の大きさが変わったときだけ。シェーダーの準備で1コマが長く止まらないよう、
## 1コマに1枚ずつ描く。手番の明るさのような色の変化は、貼った絵へ掛けるだけで済ませる(`light()`)。
## 画面の移り変わり(`travel()`)のあいだだけは、毎コマ全部を描く。

## 絵の数・置き場所が変わった(同じ絵を貼る画面が追うため)。
signal reshaped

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
## 面の数が違う姿へ動くとき、足りない面をいちばん手前の砂の下へ沈めておく深さ。
const SUNK := 24.0
const DRIFTS := 12
const CRESTS := 12
## 前の姿を渡す uniform(次の姿の名前 → 前の姿の名前)。残りの値は、色も含めてそのまま間を取る。
const SKY_FROM := {"dune_a": "from_a", "dune_b": "from_b", "dune_c": "from_c"}
const FRONT_FROM := {
	"drift": "from_drift",
	"slope": "from_slope",
	"crest": "from_crest",
	"crest_n": "from_crest_n",
	"front_y": "from_y",
}

## 空を描かず、砂の面だけを別の画面の上へ重ねる。
var bare := false
## 自分が見えていなくても描く(絵だけをほかの画面が貼るとき)。
var unseen := false
var _pose: SandPose
var _palette: SandPalette
## 奥から順。[0] が空、[1] からが手前の砂の面。
var _layers: Array[Layer] = []
var _waiting: Array[Layer] = []
var _travel: Tween
## 着く先の値(奥から順)と、着いたら外す奥の面の数。
var _ahead: Array[Dictionary] = []
var _leaving := 0
## 着いてから続けて動く先。
var _then := Callable()


class Layer:
	extends TextureRect
	## いま渡してある値。次の姿へ動くとき、ここから間を取る。
	var values := {}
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

	func assign(next: Dictionary) -> void:
		values = next
		for key: String in next:
			paint.set_shader_parameter(key, next[key])

	func render() -> void:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE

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
	_wake()
	visibility_changed.connect(_wake)
	get_tree().root.size_changed.connect(_on_window_resized)


## 姿を替える。同じ姿・同じ色なら何もしない。
func show_pose(pose: SandPose, palette: SandPalette, area: Vector2) -> void:
	if _pose == pose and _palette == palette and size == area:
		return
	_stop_travel()
	_adopt(pose, palette, area)
	_redraw_all()


## 今の姿から次の姿へ動く(GameDesign.md 9章「画面の移り変わり」)。`way` は 1 で進む(砂丘が左へ)、
## -1 で戻る(右へ)、0 でその場のまま形と色だけが変わる。
func travel(pose: SandPose, palette: SandPalette, area: Vector2, way: int, seconds: float) -> void:
	if not is_inside_tree() or _pose == null or size != area:
		show_pose(pose, palette, area)
		return
	if traveling():
		# 動いている途中で次へ押された。地形が跳ばないよう、着いてから続けて動く。
		_then = travel.bind(pose, palette, area, way, seconds)
		return
	_stop_travel()
	var before: Array[Dictionary] = []
	for layer in _layers:
		before.append(layer.values)
	var old := _pose
	var gap := pose.fronts.size() - old.fronts.size()
	# 面の数が違うときは手前から揃え、足りない奥の面は、いちばん手前の砂の下に沈んだ形にする。
	for i in maxi(gap, 0):
		before.insert(i + 1, _sunk(pose.fronts[i], old))
		_add_front(i + 1)
	_pose = pose
	_palette = palette
	_ahead = [_sky_values()]
	for front in pose.fronts:
		_ahead.append(_front_values(front))
	_leaving = maxi(-gap, 0)
	for i in _leaving:
		_ahead.insert(i + 1, _sunk(old.fronts[i], pose))
	_cover_both(old, pose)
	_waiting.clear()
	reshaped.emit()
	_wake()
	# 絵の大きさが変わると中身が消えるので、動き出すコマのうちに描いておく(Tweenは次のコマから)。
	_pass_between(0.0, before, way)
	_travel = create_tween()
	_travel.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_travel.tween_method(_pass_between.bind(before, way), 0.0, 1.0, seconds)
	_travel.finished.connect(_go_on)


## 頼まれた絵をすべて描き終えた。
func painted() -> bool:
	return _waiting.is_empty()


func traveling() -> bool:
	return _travel != null and _travel.is_running()


## 動いているあいだに見える高さを、前と次の両方の姿で覆う。
func _cover_both(old: SandPose, new: SandPose) -> void:
	var sharpness := _sharpness()
	var count := _layers.size() - 1
	for i in count:
		var area := Rect2()
		for pose: SandPose in [old, new]:
			var at := i - count + pose.fronts.size()
			if at < 0:
				continue
			var mine := _front_area(pose.fronts[at])
			area = mine if area.size == Vector2.ZERO else area.merge(mine)
		if old.fronts.size() != new.fronts.size():
			area.end.y = size.y + MARGIN
		_layers[i + 1].cover(area, sharpness)


## `front` を、`pose` のいちばん手前の砂の下へ沈めた形の値。
func _sunk(front: SandFront, pose: SandPose) -> Dictionary:
	var near: SandFront = pose.fronts.back()
	var highest := front.top
	for point in front.crest:
		highest = minf(highest, point.y)
	var drop := near.top + SUNK * pose.pattern_scale - highest
	var values := _front_values(front)
	var crest: PackedVector2Array = values["crest"]
	for i in front.crest.size():
		crest[i].y += drop
	values["crest"] = crest
	values["front_y"] = front.top + drop
	return values


func _go_on() -> void:
	_drop_leaving()
	var next := _then
	_then = Callable()
	if next.is_valid():
		next.call()


func _stop_travel() -> void:
	_then = Callable()
	if _travel != null and _travel.is_valid():
		_travel.kill()
	_travel = null
	_drop_leaving()
	for layer in _layers:
		layer.paint.set_shader_parameter("away", 0.0)


## 沈みきった奥の面を外す。
func _drop_leaving() -> void:
	if _leaving == 0:
		return
	for i in _leaving:
		_layers.pop_at(1).queue_free()
	_leaving = 0
	reshaped.emit()


func _add_front(at: int) -> void:
	var layer := Layer.new(FRONT_SHADER)
	_layers.insert(at, layer)
	add_child(layer)


func _pass_between(gone: float, before: Array[Dictionary], way: int) -> void:
	for i in _layers.size():
		var layer := _layers[i]
		var renamed: Dictionary = SKY_FROM if i == 0 else FRONT_FROM
		var values := {}
		for key: String in _ahead[i]:
			if renamed.has(key):
				values[key] = _ahead[i][key]
				layer.paint.set_shader_parameter(renamed[key], before[i][key])
			else:
				values[key] = lerp(before[i][key], _ahead[i][key], gone)
		layer.assign(values)
		layer.paint.set_shader_parameter("away", 1.0 - gone)
		layer.paint.set_shader_parameter("way", float(way))
		layer.render()


func _adopt(pose: SandPose, palette: SandPalette, area: Vector2) -> void:
	_pose = pose
	_palette = palette
	size = area
	while _layers.size() > pose.fronts.size() + 1:
		_layers.pop_back().queue_free()
	while _layers.size() < pose.fronts.size() + 1:
		var layer := Layer.new(FRONT_SHADER if _layers.size() > 0 else SKY_SHADER)
		_layers.append(layer)
		add_child(layer)


## 手前の砂の面(空は `SKY`)に掛ける色(手番の明暗)。
func light(front: int, tint: Color) -> void:
	if front + 1 < _layers.size():
		_layers[front + 1].self_modulate = tint


## 日を動かす(昇る・沈む・横へ移る)。動かしているあいだだけ、空を毎コマ描き直す。
func move_disc(at: Vector2, glow: float) -> void:
	if traveling():
		_ahead[0]["disc_at"] = at
		return
	var sky := _layers[0]
	sky.values["disc_at"] = at
	sky.paint.set_shader_parameter("disc_at", at)
	sky.paint.set_shader_parameter("sky_low", _palette.sky_low.lerp(_palette.haze, glow))
	if sky not in _waiting:
		sky.render()


## いちばん手前の砂の尾根だけを、`pose` の形に替える。描く範囲(`SandFront.top`)は変えない。
func mold(pose: SandPose) -> void:
	_pose = pose
	var values := _front_values(pose.fronts[-1])
	var layer := _layers[-1]
	for key: String in ["crest", "crest_n"]:
		if traveling():
			_ahead[-1][key] = values[key]
			continue
		layer.values[key] = values[key]
		layer.paint.set_shader_parameter(key, values[key])
	if traveling():
		return
	if layer not in _waiting:
		layer.render()


## いちばん手前の砂へ、`extra` の盛り上がりを足して描き直す。空なら姿のとおりに戻る。
## 画面の移り変わりのあいだは何もせず、false を返す。
func heap(extra: Array[Vector3]) -> bool:
	if traveling():
		return false
	var drifts := PackedVector3Array(_pose.fronts[-1].drifts + extra)
	drifts.resize(DRIFTS)
	var layer := _layers[-1]
	layer.values["drift"] = drifts
	layer.paint.set_shader_parameter("drift", drifts)
	if layer not in _waiting:
		layer.render()
	return true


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


## 奥から順の絵。[0] が空(ほかの画面が同じ絵を貼るとき)。
func pictures() -> Array[TextureRect]:
	var all: Array[TextureRect] = []
	all.assign(_layers)
	return all


func _redraw_all() -> void:
	if _pose == null:
		return
	var sharpness := _sharpness()
	_layers[0].visible = not bare
	if not bare:
		_layers[0].cover(Rect2(Vector2.ZERO, size).grow(MARGIN), sharpness)
		_layers[0].assign(_sky_values())
	for i in _pose.fronts.size():
		_layers[i + 1].cover(_front_area(_pose.fronts[i]), sharpness)
		_layers[i + 1].assign(_front_values(_pose.fronts[i]))
	_waiting = _layers.slice(1 if bare else 0)
	reshaped.emit()
	_wake()


func _sharpness() -> float:
	return clampf(ScreenOrientation.pixel_scale(), 1.0, MAX_SHARPNESS)


func _sky_values() -> Dictionary:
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
	return values


func _front_area(front: SandFront) -> Rect2:
	var top := front.top - RISE * _pose.pattern_scale
	return Rect2(-MARGIN, top, size.x + MARGIN * 2.0, front.bottom + MARGIN - top)


func _front_values(front: SandFront) -> Dictionary:
	var drifts := PackedVector3Array(front.drifts)
	drifts.resize(DRIFTS)
	var crest := PackedVector2Array(front.crest)
	crest.resize(CRESTS)
	var values := front_values(front, _palette, size.y, _pose.pattern_scale)
	values["drift"] = drifts
	values["slope"] = front.slope
	values["crest"] = crest
	values["crest_n"] = front.crest.size()
	return values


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
	set_process((unseen or is_visible_in_tree()) and not _waiting.is_empty())


func _process(_delta: float) -> void:
	var layer: Layer = _waiting.pop_front()
	layer.render()
	_wake()


func _on_window_resized() -> void:
	_redraw_all()
