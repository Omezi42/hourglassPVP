class_name SandView
extends Control
## 全画面でひと続きの地形(`SandLand`)を、1つの画面の奥に貼る。空と手前の砂のあいだへ `middle` を挟む。

## 日の前に立つ器・砂に埋まる板。
var middle := Control.new()
var _panes: Array[TextureRect] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(middle)


func _ready() -> void:
	SandLand.scene().reshaped.connect(_follow)
	_follow()


func _follow() -> void:
	var pictures := SandLand.scene().pictures()
	while _panes.size() > pictures.size():
		_panes.pop_back().queue_free()
	while _panes.size() < pictures.size():
		var pane := TextureRect.new()
		pane.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pane.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		add_child(pane)
		if _panes.is_empty():
			move_child(pane, 0)
		_panes.append(pane)
	for i in pictures.size():
		_panes[i].texture = pictures[i].texture
		_panes[i].position = pictures[i].position
		_panes[i].size = pictures[i].size
