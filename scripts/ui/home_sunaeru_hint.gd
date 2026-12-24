class_name HomeSunaeruHint
extends Control
## 誘導対局を飛ばした人の最初のホームで、すなえるが1行だけ話す(GameDesign.md 18章)。
## 練習の入口(ルールブック)の下へ飛んできて、小さな板の上からそれを見上げる。操作の説明はしない。**1回出したら二度と出さない**
## (出すかどうかは `Main` が「初めてのホーム」から決める)。すなえるか言葉を押すか、ほかの操作へ移ると消える。

const LINE := "練習したくなったら、ここだよ"
const DELAY := 0.6
const FADE := 0.35
const FLY_SECONDS := 0.6
## 飛んでくる元の、立つ所からの隔たり。
const FLY_FROM := Vector2(120.0, 60.0)
const SHADOW_SHIFT := Vector2(3.0, 5.0)
const SHADOW_ALPHA := 0.45


## 置き方。すなえるの足元は指す先の中心からの隔たりで、板の上の縁に立つ。板は左へ伸びる。
class Plan:
	extends RefCounted
	var foot := Vector2(0.0, 106.0)
	var tall := 64.0
	var px := 19
	var board := 46.0
	var padding := 20.0
	## すなえるの足元から板の右端まで。
	var right := 44.0


var _target: Control
var _plan := Plan.new()
var _figure := Sunaeru.new()
var _board := Control.new()
var _tracker := PressTracker.new()
var _tween: Tween
var _dismissed := false


func _init(target: Control) -> void:
	_target = target
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_board.draw.connect(_draw_board)
	add_child(_board)
	add_child(_figure)


## 出す。指す先(ルールブックのボタン)の位置が決まるまで1コマ待ち、遅れて飛んでくる。
func show_hint(portrait: bool) -> void:
	modulate.a = 0.0
	await get_tree().process_frame
	if _dismissed or not is_inside_tree():
		return
	apply_orientation(portrait)
	var rest := _figure.position
	_figure.position = rest + FLY_FROM
	_tween = create_tween()
	_tween.tween_interval(DELAY)
	_tween.tween_property(self, "modulate:a", 1.0, FADE)
	(
		_tween
		. parallel()
		. tween_property(_figure, "position", rest, FLY_SECONDS)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_OUT)
	)
	_tween.tween_callback(_figure.cheer)
	# ホームから離れたら消す(次にホームへ戻っても出さない)。
	get_parent().visibility_changed.connect(_on_parent_visibility_changed)


## 向きに合わせて大きさを替え、指す先の真下へ置き直す。
func apply_orientation(portrait: bool) -> void:
	_plan = Plan.new()
	if portrait:
		_plan.foot = Vector2(0.0, 132.0)
		_plan.tall = 82.0
		_plan.px = 26
		_plan.board = 64.0
		_plan.padding = 26.0
		_plan.right = 56.0
	var aim := _target.get_global_rect().get_center()
	var width := SandText.width_of(LINE, _plan.px) + _plan.padding * 2.0
	var above := _plan.tall * Sunaeru.FULL_HEIGHT
	position = aim + _plan.foot + Vector2(_plan.right - width, -above)
	size = Vector2(width, above + _plan.board)
	_figure.stand(_plan.tall)
	_figure.position = Vector2(width - _plan.right, above)
	_figure.look_at_spot(aim - position)
	_board.position = Vector2(0.0, above)
	_board.queue_redraw()


func dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


func _gui_input(event: InputEvent) -> void:
	if _tracker.feed(event, size) == PressTracker.Result.CONFIRMED:
		dismiss()


func _on_parent_visibility_changed() -> void:
	if not get_parent().visible:
		_dismissed = true
		queue_free()


func _draw_board() -> void:
	var palette := SandPalette.today()
	var ci := _board.get_canvas_item()
	var face := Rect2(0.0, 0.0, size.x, _plan.board)
	var cast := Rect2(face.position + SHADOW_SHIFT, face.size)
	UiKit.fill(ci, UiKit.rr(cast, SandSlab.CORNER), Color(palette.plate_low, SHADOW_ALPHA))
	SandSlab.draw_plank(ci, face, palette, SandSlab.LIP * 0.5)
	var at := Vector2(_plan.padding, face.get_center().y + _plan.px * SandSlab.BASELINE)
	SandText.line(_board, LINE, at, _plan.px, palette.text)
