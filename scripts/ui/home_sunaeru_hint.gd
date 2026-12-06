class_name HomeSunaeruHint
extends Control
## 誘導対局を飛ばした人の最初のホームで、すなえるが1行だけ話す吹き出し(GameDesign.md 18章)。
## 練習の入口(ルールブック)を指すだけで、操作の説明はしない。**1回出したら二度と出さない**
## (出すかどうかは `Main` が「初めてのホーム」から決める)。画面のどこかを押すか、ほかの操作へ移ると消える。

const LINE := "練習したくなったら、ここだよ"
const FONT_SIZE := 16
const PORTRAIT_FONT_SIZE := 22
const PORTRAIT_SIZE := Vector2(44, 58)
const PORTRAIT_SIZE_PORTRAIT := Vector2(60, 80)
## 角の丸みと縁の太さは `UiKit` が短辺から決める。三角を角と縁にかからせないための目安。
const FRAME := 3.0
const CORNER := 12.0
const MARGIN := 10.0
const GAP := 10.0
## 吹き出しの先(三角)の背丈と半幅、指す先との間。
const TAIL_HEIGHT := 10.0
const TAIL_HALF_WIDTH := 9.0
const TARGET_GAP := 4.0
## 画面の端から空ける幅。
const EDGE_MARGIN := 16.0
const DELAY := 0.6
const FADE := 0.35

var _target: Control
var _portrait_layout := false
var _panel: PanelContainer
var _label: Label
var _sunaeru: SunaeruPortrait
var _tween: Tween
var _dismissed := false


func _init(target: Control) -> void:
	_target = target
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	draw.connect(_draw_tail)
	_panel = PanelContainer.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_panel.gui_input.connect(_on_panel_input)
	var base: StyleBox = load("res://resources/theme/content_panel.tres")
	if base is CodedPanelStyle:
		var style := base.duplicate() as CodedPanelStyle
		style.opaque = true
		style.content_margin_left = MARGIN
		style.content_margin_right = MARGIN + GAP
		style.content_margin_top = MARGIN
		style.content_margin_bottom = MARGIN
		_panel.add_theme_stylebox_override("panel", style)
	add_child(_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", GAP)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(row)
	_sunaeru = SunaeruPortrait.new()
	row.add_child(_sunaeru)
	_label = Label.new()
	_label.text = LINE
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.add_theme_color_override("font_color", UiPalette.IVORY)
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_label)


## 出す。指す先(ルールブックのボタン)の位置が決まるまで1コマ待ち、遅れて薄れから現れる。
func show_hint(portrait: bool) -> void:
	modulate.a = 0.0
	await get_tree().process_frame
	if _dismissed or not is_inside_tree():
		return
	apply_orientation(portrait)
	_tween = create_tween()
	_tween.tween_interval(DELAY)
	_tween.tween_property(self, "modulate:a", 1.0, FADE)
	# ホームから離れたら消す(次にホームへ戻っても出さない)。
	get_parent().visibility_changed.connect(_on_parent_visibility_changed)


## 向きに合わせて文字・立ち絵を替え、指す先の真下へ置き直す。
func apply_orientation(portrait: bool) -> void:
	_portrait_layout = portrait
	_label.add_theme_font_size_override("font_size", PORTRAIT_FONT_SIZE if portrait else FONT_SIZE)
	_sunaeru.custom_minimum_size = PORTRAIT_SIZE_PORTRAIT if portrait else PORTRAIT_SIZE
	_panel.reset_size()
	var target := _target.get_global_rect()
	var parent_width: float = get_parent_area_size().x
	size = _panel.size + Vector2(0.0, TAIL_HEIGHT)
	var left := clampf(
		target.end.x - size.x + EDGE_MARGIN, EDGE_MARGIN, parent_width - size.x - EDGE_MARGIN
	)
	position = Vector2(left, target.end.y + TARGET_GAP)
	_panel.position = Vector2(0.0, TAIL_HEIGHT)
	queue_redraw()


func dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if _tween != null and _tween.is_valid():
		_tween.kill()
	var fade := create_tween()
	fade.tween_property(self, "modulate:a", 0.0, FADE)
	fade.tween_callback(queue_free)


func _on_panel_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		dismiss()


func _on_parent_visibility_changed() -> void:
	if not get_parent().visible:
		_dismissed = true
		queue_free()


## 指す先の下から、吹き出しの上辺へ向かう三角。
func _draw_tail() -> void:
	var tip_x := clampf(
		_target.get_global_rect().get_center().x - position.x,
		CORNER + TAIL_HALF_WIDTH,
		size.x - CORNER - TAIL_HALF_WIDTH
	)
	var points := PackedVector2Array(
		[
			Vector2(tip_x - TAIL_HALF_WIDTH, TAIL_HEIGHT + FRAME),
			Vector2(tip_x, 0.0),
			Vector2(tip_x + TAIL_HALF_WIDTH, TAIL_HEIGHT + FRAME),
		]
	)
	ShapePaint.colored_polygon(get_canvas_item(), points, UiPalette.BRASS)
