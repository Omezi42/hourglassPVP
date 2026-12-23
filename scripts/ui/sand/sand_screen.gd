class_name SandScreen
extends Control
## 地形の上に組む画面の土台(Architecture.md 10.24節)。奥から 空 → `middle`(器・板)→ 手前の砂 → `face`(字・入口)。
##
## 継いだ側は `_compose()` で、いまの向き(`portrait`)と今日の色に合わせて全部を置き直す。

const LEAVE_SECONDS := 0.12
const ARRIVE_SECONDS := 0.18

var middle: Control
var face := Control.new()
var portrait := false
var _view: SandView
var _pose_name := ""
## 組んだときの色。変わっていたら、出すときに組み直す。
var _palette: SandPalette
var _day_tween: Tween


func _init(pose_name: String) -> void:
	_pose_name = pose_name
	anchor_right = 1.0
	anchor_bottom = 1.0
	_view = SandView.new(pose_name)
	middle = _view.middle
	add_child(_view)
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.anchor_right = 1.0
	face.anchor_bottom = 1.0
	add_child(face)


## 地形を動かさずに、この画面の姿にする。
func settle() -> void:
	_stop_day()
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	SandLand.settle(_pose_name)
	_recolor()
	fade(1.0)


## 縦横が変わったときに `Main` から呼ばれる(Architecture.md 4.7節)。
func apply_orientation(to_portrait: bool) -> void:
	portrait = to_portrait
	_palette = SandPalette.today()
	_compose()
	if SandLand.here() == _pose_name:
		SandLand.settle(_pose_name)


## 上に載る字と器の濃さ。
func fade(alpha: float) -> void:
	middle.modulate.a = alpha
	face.modulate.a = alpha


## 次の画面へ移る(GameDesign.md 9章「画面の移り変わり」)。地形が動くあいだに、いまの画面の字と器が薄れ、
## 着いたところで次の画面のものが現れる。次の画面は最初から押せる。`way` は 1 で進む、-1 で戻る。
func hand_over(next: SandScreen, way: int, tween: Tween) -> void:
	_stop_day()
	next._stop_day()
	mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	# 移り変わりの途中で次へ押されたときは、まだ薄い自分から続ける。
	modulate.a = 1.0
	next.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	next.modulate.a = 0.0
	next.fade(0.0)
	next.visible = true
	next._recolor()
	SandLand.travel(next._pose_name, way)
	tween.tween_method(fade, face.modulate.a, 0.0, LEAVE_SECONDS)
	tween.tween_callback(_step_aside.bind(next))
	tween.tween_method(next.fade, 0.0, 1.0, ARRIVE_SECONDS)


func _step_aside(next: SandScreen) -> void:
	visible = false
	next.modulate.a = 1.0


## その場で色だけが替わる(開いているあいだに、今日のカードが替わったとき)。
func change_day() -> void:
	_stop_day()
	SandLand.travel(_pose_name, 0)
	_day_tween = create_tween()
	_day_tween.tween_method(fade, face.modulate.a, 0.0, LEAVE_SECONDS)
	_day_tween.tween_callback(_recolor)
	_day_tween.tween_method(fade, 0.0, 1.0, ARRIVE_SECONDS)


func _stop_day() -> void:
	if _day_tween != null and _day_tween.is_valid():
		_day_tween.kill()
	_recolor()


func _recolor() -> void:
	if _palette == SandPalette.today():
		return
	_palette = SandPalette.today()
	_compose()
	_repaint(self)


static func _repaint(node: Node) -> void:
	var item := node as CanvasItem
	if item != null:
		item.queue_redraw()
	for child in node.get_children():
		_repaint(child)


func _compose() -> void:
	pass
