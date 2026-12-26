class_name SandView
extends Control
## 全画面でひと続きの地形(`SandLand`)を、1つの画面の奥に貼る。空と手前の砂のあいだへ `middle` を、
## 面と面のあいだへ `ledge()` を挟む。

## 日の前に立つ器・砂に埋まる板。
var middle := Control.new()
var _pose_name := ""
var _panes: Array[TextureRect] = []
## 面ごとの、その手前の層。使う面だけ作る。
var _ledges: Array[Control] = []
## `middle` と一緒に薄れる層。面の番号で引く。
var _standing: Dictionary[int, Control] = {}
var _buried: Control
var _over_sand: Control


func _init(pose_name: String) -> void:
	_pose_name = pose_name
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)


func _ready() -> void:
	SandLand.scene().reshaped.connect(_follow)
	_follow()


## `front` 番目の面(奥から)の手前で、次の面の奥になる層(稜線に立つ器)。
func ledge(front: int) -> Control:
	while _ledges.size() <= front:
		_ledges.append(_add_layer())
		_line_up()
	return _ledges[front]


## いちばん手前の砂の面のすぐ奥になる層(手前の砂に埋まる板)。面の数は縦横で違うことがあるので、
## `ledge()` の番号では指さない。
func buried() -> Control:
	if _buried == null:
		_buried = _add_layer()
		_line_up()
	return _buried


## いちばん手前の砂の面のすぐ手前になる層(板から払った砂)。
func over_sand() -> Control:
	if _over_sand == null:
		_over_sand = _add_layer()
		_line_up()
	return _over_sand


## `ledge(front)` のうち、画面が替わるときに `middle` と一緒に薄れる所。器はここへ、砂に埋まる板は `ledge()` へ置く。
func standing(front: int) -> Control:
	if not _standing.has(front):
		var layer := Control.new()
		layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.modulate.a = middle.modulate.a
		_standing[front] = layer
		ledge(front).add_child(layer)
	return _standing[front]


func fade(alpha: float) -> void:
	middle.modulate.a = alpha
	for layer: Control in _standing.values():
		layer.modulate.a = alpha


## この画面に貼った地形だけを、色を掛けて暗くする(時が止まる見せ場)。
func light(tint: Color) -> void:
	for pane in _panes:
		pane.self_modulate = tint


## 空と、日の前に立つ物を外して砂の面だけを残す(同じ空の上で、砂の面だけを入れ替えるとき)。
func drop_sky() -> void:
	middle.hide()
	_panes[0].hide()


func _add_layer() -> Control:
	var layer := Control.new()
	layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(layer)
	return layer


func _follow() -> void:
	var pictures := SandLand.scene().pictures()
	while _panes.size() > pictures.size():
		_panes.pop_back().queue_free()
	while _panes.size() < pictures.size():
		var pane := TextureRect.new()
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pane.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(pane)
		_panes.append(pane)
	for i in pictures.size():
		_panes[i].texture = pictures[i].texture
		_panes[i].position = pictures[i].position
		_panes[i].size = pictures[i].size
	_line_up()


## 奥から順に並べる。ほかの画面から移ってくるあいだは、この画面に無い面が空のすぐ手前に加わる。
func _line_up() -> void:
	var stack: Array[Control] = []
	stack.assign(_panes)
	var own := mini(SandLand.front_count(_pose_name), maxi(_panes.size() - 1, 0))
	for i in range(_ledges.size() - 1, -1, -1):
		stack.insert(mini(_panes.size() - own + i + 1, stack.size()), _ledges[i])
	if _buried != null:
		stack.insert(maxi(stack.find(_panes.back()), 0) if _panes else stack.size(), _buried)
	stack.insert(_panes.size() - own, middle)
	if _over_sand != null:
		stack.append(_over_sand)
	for i in stack.size():
		move_child(stack[i], i)
