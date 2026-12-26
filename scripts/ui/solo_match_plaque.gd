class_name SoloMatchPlaque
extends Control
## ソロモードの対局中の札(GameDesign.md 27章「対局中の札」)。
## 直前の手の列(`CardMatchActionHistory`)と同じく、砂の上へ字を直に置く。横は手番の板の下、
## 縦は直前の手の3件目の場所。生成・更新・後始末は `CardMatchSolo` が持つ
## (Architecture.md 10.15節)。
##
## 特殊ルールの全文は、触れている(乗せている)間だけ、手札の一言(`HandCard`)と同じ濃い面に出す。

## 左端の砂色の線と、字までの間。
const LINE_WIDTH := 4.0
const TEXT_LEFT := 14.0
## 行の下端(札の高さに対する比)。横は3行、縦は名前と目標(目標の無い対局は強さ)の2行。
const ROWS: Array[float] = [0.22, 0.56, 0.90]
const COMPACT_ROWS: Array[float] = [0.42, 0.86]

## 残りの数が変わった瞬間の跳ね。
const PUNCH_DURATION := 0.25
const PUNCH_SCALE := 0.3

## 特殊ルールの全文を出す面。字の折り返しの幅と、字の大きさに対する余白・行の高さ・角の丸み。
const RULE_ROOM := 300.0
const RULE_PADDING := 0.9
const RULE_ROW := 1.6
const RULE_CORNER := 0.35
const RULE_ALPHA := 0.94
## 札と面の間。
const RULE_GAP := 10.0

var _screen: Control
var _solo: CardMatchSolo
var _font: Font
var _gate: SoloGateData
var _belong_text := ""
var _level_text := ""
var _goal_lead := ""
var _goal_value := -1
var _goal_tail := ""
var _prev_goal_value := -1
var _goal_punch := 0.0
var _punch_tween: Tween
var _rule: PaintedShape
var _compact := false
var _kind_px := 17
var _sub_px := 13


func _init(screen: Control, solo: CardMatchSolo) -> void:
	_screen = screen
	_solo = solo
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)


func _ready() -> void:
	_font = TextGlyphs.ui_font()
	visible = false
	_rule = PaintedShape.new(_paint_rule)
	_rule.visible = false
	add_child(_rule)
	apply_layout(_screen.layout)


func apply_layout(layout: CardMatchLayout) -> void:
	_compact = layout.portrait
	position = layout.plaque_rect.position
	size = layout.plaque_rect.size
	_kind_px = layout.history_font
	_sub_px = layout.history_small_font
	queue_redraw()


func start(challenge: SoloChallenge) -> void:
	_gate = challenge.gate
	_belong_text = "関門"
	_level_text = challenge.level_name()
	if challenge.is_weekly():
		_belong_text = WeeklyBoss.NAME
	elif _gate.is_boss():
		_belong_text = "主"
	_prev_goal_value = -1
	_goal_punch = 0.0
	visible = true
	_sync_goal()
	queue_redraw()


func close() -> void:
	_gate = null
	visible = false
	_rule.visible = false


## 手番開始・破壊のたびに呼ぶ(特殊勝利条件の関門だけ持つ残りの数の更新元)。
func refresh() -> void:
	if _gate == null:
		return
	_sync_goal()
	queue_redraw()


func _sync_goal() -> void:
	_goal_lead = ""
	_goal_tail = ""
	_goal_value = _solo.remaining()
	if _goal_value < 0:
		return
	match _gate.win_condition:
		SoloGateData.WinCondition.SURVIVE_TURNS, SoloGateData.WinCondition.WIN_WITHIN_TURNS:
			_goal_lead = "あと"
			_goal_tail = "手番"
		SoloGateData.WinCondition.DESTROY_ALL_ENEMY_UNITS:
			_goal_lead = "相手の場に あと"
			_goal_tail = "体"
	if _prev_goal_value >= 0 and _goal_value != _prev_goal_value:
		_start_punch()
	_prev_goal_value = _goal_value


func _start_punch() -> void:
	_goal_punch = 1.0
	if _punch_tween != null and _punch_tween.is_valid():
		_punch_tween.kill()
	_punch_tween = create_tween()
	_punch_tween.set_ease(Tween.EASE_OUT)
	_punch_tween.tween_method(_set_goal_punch, 1.0, 0.0, PUNCH_DURATION)


func _set_goal_punch(value: float) -> void:
	_goal_punch = value
	queue_redraw()


## 横は手前の砂丘の明るい砂、縦は奥の砂丘の空の上に載るため、字の色を下地に合わせる。
func _draw() -> void:
	if _gate == null:
		return
	var palette := SandPalette.today()
	var strong := palette.text if _compact else palette.ink
	var soft := palette.soft if _compact else palette.ink_soft
	draw_rect(Rect2(0.0, 0.0, LINE_WIDTH, size.y), palette.accent)
	var room := size.x - TEXT_LEFT
	if _compact:
		_text(_row(COMPACT_ROWS[0]), _gate.display_name, _kind_px, strong, room)
		if _goal_value >= 0:
			_draw_goal(_row(COMPACT_ROWS[1]), room, soft)
		else:
			_draw_belong(_row(COMPACT_ROWS[1]), room, soft, strong)
		return
	_draw_belong(_row(ROWS[0]), room, soft, strong)
	_text(_row(ROWS[1]), _gate.display_name, _kind_px, strong, room)
	if _goal_value >= 0:
		_draw_goal(_row(ROWS[2]), room, strong)


func _row(ratio: float) -> Vector2:
	return Vector2(TEXT_LEFT, size.y * ratio)


## 所属と、字1つぶん空けて濃い字で強さ。
func _draw_belong(pos: Vector2, room: float, soft: Color, strong: Color) -> void:
	_text(pos, _belong_text, _sub_px, soft, room)
	var used := SandText.width_of(_belong_text, _sub_px) + _sub_px
	_text(pos + Vector2(used, 0.0), _level_text, _sub_px, strong, room - used)


func _draw_goal(pos: Vector2, max_width: float, color: Color) -> void:
	var text := "%s %d %s" % [_goal_lead, _goal_value, _goal_tail]
	var boost := 1.0 + _goal_punch * PUNCH_SCALE
	draw_set_transform(pos, 0.0, Vector2.ONE * boost)
	_text(Vector2.ZERO, text, _sub_px, color, max_width / boost)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 幅を超える文字は`…`で切る(`CardMatchActionHistory._text()`と同じ流儀)。
func _text(pos: Vector2, value: String, font_size: int, color: Color, max_width: float) -> void:
	var shown := value
	while (
		shown.length() > 1
		and _font.get_string_size(shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > max_width
	):
		shown = shown.left(shown.length() - 2) + "…"
	draw_string(_font, pos, shown, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _on_mouse_entered() -> void:
	if _gate == null:
		return
	_rule.visible = true
	_rule.repaint()


func _on_mouse_exited() -> void:
	_rule.visible = false


## 特殊ルールの全文。横は札の右、縦は札が画面の右端にあるため下へ、右端をそろえて出す。
func _paint_rule(shape: PaintedShape) -> void:
	var rows := SandText.paragraph(_gate.description, _kind_px, RULE_ROOM)
	var pad := _kind_px * RULE_PADDING
	var step := _kind_px * RULE_ROW
	var wide := 0.0
	for row in rows:
		wide = maxf(wide, SandText.width_of(row, _kind_px))
	var box := Rect2(size.x + RULE_GAP, 0.0, wide + pad * 2.0, step * rows.size() + pad)
	if _compact:
		box.position = Vector2(size.x - box.size.x, size.y + RULE_GAP)
	var palette := SandPalette.today()
	var plate := Color(palette.plate_low, RULE_ALPHA)
	UiKit.fill(shape.get_canvas_item(), UiKit.rr(box, _kind_px * RULE_CORNER), plate)
	for i in rows.size():
		var middle := box.position.y + pad * 0.5 + step * (i + 0.5)
		var at := Vector2(box.position.x + pad, middle + _kind_px * SandMarks.BASELINE)
		SandText.line(shape, rows[i], at, _kind_px, palette.text)
