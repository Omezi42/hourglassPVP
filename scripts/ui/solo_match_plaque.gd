class_name SoloMatchPlaque
extends Control
## 遠征の対局中に出す「遠征の札」(GameDesign.md 27章「画面」節「遠征の札」)。
## 直前の手の列(`CardMatchActionHistory`)と同じく、砂の上へ字を直に置く。横は手番の板の下、
## 縦は直前の手の3件目の場所。生成・更新・後始末は `CardMatchSolo` が持つ
## (Architecture.md 10.15節)。遠征以外の対局では作らない。
##
## 「段目」の行き先の説明はホバーで出す(対局・最終戦は説明を持たないため出さない)。
## `CardDetailPanel` はカードの絵・紋章・総量を前提に組まれており、関門のような
## カードでないものの説明だけを出す用途には合わないため、同じ額縁の見た目
## (`content_panel.tres`)で文字だけを出す小さいパネルをここに持つ。

## 左端の砂色の線と、字までの間。
const LINE_WIDTH := 4.0
const TEXT_LEFT := 14.0
## 行の下端(札の高さに対する比)。横は3行、縦は種別と目標(目標の無い対局は段目)の2行。
const ROWS: Array[float] = [0.22, 0.56, 0.90]
const COMPACT_ROWS: Array[float] = [0.42, 0.86]

## 残りの数が変わった瞬間の跳ね(`WorkshopStockItem`の「2/2」バッジと同じ流儀)。
const PUNCH_DURATION := 0.25
const PUNCH_SCALE := 0.3

## 関門の説明パネル(額縁だけ`CardDetailPanel`と共通の`content_panel.tres`)。
const HOVER_STYLE := "res://resources/theme/content_panel.tres"
const HOVER_WIDTH := 300.0
const HOVER_MARGIN := 14.0
## 札の右へ余白ぶんずらして出す(札は左端に固定されており、右側は卓の余白のため)。
const HOVER_OFFSET := Vector2(10.0, 0.0)

var _screen: Control
var _solo: CardMatchSolo
var _font: Font
var _run: SoloRun
var _gate: SoloGateData
var _floor_text := ""
var _kind_text := ""
var _goal_lead := ""
var _goal_value := -1
var _goal_tail := ""
var _prev_goal_value := -1
var _goal_punch := 0.0
var _punch_tween: Tween
var _hover_panel: PanelContainer
var _hover_label: Label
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
	_build_hover_panel()
	apply_layout(_screen.layout)


func apply_layout(layout: CardMatchLayout) -> void:
	_compact = layout.portrait
	position = layout.plaque_rect.position
	size = layout.plaque_rect.size
	_kind_px = layout.history_font
	_sub_px = layout.history_small_font
	queue_redraw()


## 遠征の対局を始めたときに呼ぶ(GameDesign.md 27章)。
func start(run: SoloRun, gate: SoloGateData) -> void:
	_run = run
	_gate = gate
	var lead := "遠征" if run.weekly_id.is_empty() else SoloRun.WEEKLY_NAME
	if run.depth > 0:
		_floor_text = "%s ・ 深さ%d ・ %d段目" % [lead, run.depth, run.floor + 1]
	else:
		_floor_text = "%s ・ %d段目" % [lead, run.floor + 1]
	if run.floor == SoloRun.FLOOR_COUNT - 1:
		_kind_text = "主『%s』" % gate.display_name if gate != null else "最終戦"
	elif gate != null:
		_kind_text = "関門『%s』" % gate.display_name
	else:
		_kind_text = "対局"
	_prev_goal_value = -1
	_goal_punch = 0.0
	visible = true
	_sync_goal()
	queue_redraw()


func close() -> void:
	_run = null
	_gate = null
	visible = false
	_hover_panel.visible = false


## 手番開始・破壊のたびに呼ぶ(特殊勝利条件の関門だけ持つ残りの数の更新元)。
func refresh() -> void:
	if _run == null:
		return
	_sync_goal()
	queue_redraw()


func _sync_goal() -> void:
	_goal_lead = ""
	_goal_tail = ""
	_goal_value = _solo.remaining_for(_gate)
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
	if _run == null:
		return
	var palette := SandPalette.today()
	var strong := palette.text if _compact else palette.ink
	var soft := palette.soft if _compact else palette.ink_soft
	draw_rect(Rect2(0.0, 0.0, LINE_WIDTH, size.y), palette.accent)
	var room := size.x - TEXT_LEFT
	if _compact:
		_text(_row(COMPACT_ROWS[0]), _kind_text, _kind_px, strong, room)
		if _goal_value >= 0:
			_draw_goal(_row(COMPACT_ROWS[1]), room, soft)
		else:
			_text(_row(COMPACT_ROWS[1]), _floor_text, _sub_px, soft, room)
		return
	_text(_row(ROWS[0]), _floor_text, _sub_px, soft, room)
	_text(_row(ROWS[1]), _kind_text, _kind_px, strong, room)
	if _goal_value >= 0:
		_draw_goal(_row(ROWS[2]), room, strong)


func _row(ratio: float) -> Vector2:
	return Vector2(TEXT_LEFT, size.y * ratio)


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


## 関門の説明(GameDesign.md 27章「関門(特殊ルール)」)。対局・最終戦は説明を持たないため出さない。
func _on_mouse_entered() -> void:
	if _gate == null:
		return
	_hover_label.text = _gate.description
	# 縦の札は列の右端にあるため、右ではなく下へ、札の右端に揃えて出す。
	_hover_panel.position = (
		Vector2(size.x - HOVER_WIDTH, size.y + HOVER_OFFSET.x)
		if _compact
		else Vector2(size.x, 0.0) + HOVER_OFFSET
	)
	_hover_panel.visible = true
	_hover_panel.move_to_front()


func _on_mouse_exited() -> void:
	_hover_panel.visible = false


func _build_hover_panel() -> void:
	_hover_panel = PanelContainer.new()
	_hover_panel.custom_minimum_size = Vector2(HOVER_WIDTH, 0)
	var style: StyleBox = load(HOVER_STYLE)
	if style != null:
		_hover_panel.add_theme_stylebox_override("panel", style)
	_hover_panel.visible = false
	# パネルは押す操作を持たない(GameDesign.md 27章)。ホバーを奪うと札自体から
	# 外れた扱いになり、消えたり点滅したりするため触らせない。
	_hover_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var margin := MarginContainer.new()
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, HOVER_MARGIN)
	_hover_panel.add_child(margin)
	_hover_label = Label.new()
	_hover_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hover_label.custom_minimum_size = Vector2(HOVER_WIDTH - HOVER_MARGIN * 2.0, 0)
	_hover_label.add_theme_font_size_override("font_size", UiPalette.T_SMALL)
	_hover_label.add_theme_color_override("font_color", UiPalette.IVORY)
	margin.add_child(_hover_label)
	add_child(_hover_panel)
