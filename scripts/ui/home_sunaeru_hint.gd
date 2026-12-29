class_name HomeSunaeruHint
extends Control
## 誘導対局を飛ばした人の最初のホームで、すなえるが1行だけ話す(GameDesign.md 18章)。
## 練習の入口(ルールブック)の下へ飛んできて、小さな板の隣からそれを見上げる。操作の説明はしない。**1回出したら二度と出さない**
## (出すかどうかは `Main` が「初めてのホーム」から決める)。すなえるか言葉を押すか、ほかの操作へ移ると消える。

const LINE := "練習したくなったらここだよ"
const DELAY := 0.6
const FADE := 0.35
const FLY_SECONDS := 0.6
## 飛んでくる元の、立つ所からの隔たり。
const FLY_FROM := Vector2(120.0, 60.0)
const SHADOW_SHIFT := Vector2(3.0, 5.0)
const SHADOW_ALPHA := 0.45


## 置き方。板は上の帯のすぐ下で、右端を下の列にそろえる。すなえるはその左に立つ。
class Plan:
	extends RefCounted
	## 板の上端と右端。
	var corner := Vector2(1224.0, 74.0)
	var px := 19
	var board := 40.0
	var padding := 20.0
	var tall := 58.0
	## 板の左下から、すなえるの足元まで。
	var foot := Vector2(-36.0, 0.0)


var _target: Control
var _plan := Plan.new()
var _figure := Sunaeru.new()
var _board := Control.new()
## 誘導対局で話題の所を囲む線と同じもの。「ここ」が本のことだと分かるように、本を囲む。
var _mark := TutorialMarks.Mark.new()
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
	_mark.visible = false
	add_child(_mark)
	set_process(false)


func _process(_delta: float) -> void:
	_mark.beat(Time.get_ticks_msec() * 0.001)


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


## 向きに合わせて大きさと場所を替える。
func apply_orientation(portrait: bool) -> void:
	_plan = Plan.new()
	if portrait:
		_plan.corner = Vector2(692.0, 94.0)
		_plan.px = 20
		_plan.padding = 30.0
		_plan.tall = 50.0
		_plan.foot = Vector2(-34.0, 4.0)
	var wide := SandText.width_of(LINE, _plan.px) + _plan.padding * 2.0
	var plank := Rect2(_plan.corner - Vector2(wide, 0.0), Vector2(wide, _plan.board))
	var foot := Vector2(plank.position.x, plank.end.y) + _plan.foot
	var body := Vector2(_plan.tall, _plan.tall * Sunaeru.FULL_HEIGHT)
	var area := plank.merge(Rect2(foot - Vector2(body.x * 0.5, body.y), body))
	position = area.position
	size = area.size
	_figure.stand(_plan.tall)
	_figure.position = foot - position
	var book := _target.get_global_rect()
	_figure.look_at_spot(book.get_center() - position)
	_mark.aim(TutorialFocus.Spot.over(Rect2(book.position - position, book.size)), true)
	_mark.visible = true
	set_process(true)
	_board.position = plank.position - position
	_board.size = plank.size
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


## 押せるのは板とすなえるの上だけ。間の空いた所は、後ろにある帯のボタンへ通す。
func _has_point(point: Vector2) -> bool:
	var half := _plan.tall * 0.5
	var body := Rect2(_figure.position - Vector2(half, _plan.tall), Vector2.ONE * _plan.tall)
	return Rect2(_board.position, _board.size).has_point(point) or body.has_point(point)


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
	var face := Rect2(Vector2.ZERO, _board.size)
	var cast := Rect2(face.position + SHADOW_SHIFT, face.size)
	UiKit.fill(ci, UiKit.rr(cast, SandSlab.CORNER), Color(palette.plate_low, SHADOW_ALPHA))
	SandSlab.draw_plank(ci, face, palette, SandSlab.LIP * 0.5)
	var at := Vector2(_plan.padding, face.get_center().y + _plan.px * SandSlab.BASELINE)
	SandText.line(_board, LINE, at, _plan.px, palette.text)
