class_name AccountLooksTabs
extends VBoxContainer
## アカウント画面の右カラム(GameDesign.md 14章)。「アイコン / 称号 / プレイマット / エモート」の4つのタブ。
## 所有しているものだけを並べ、選ばれたら通知する。保存は画面側が持つ(エモートだけは枠を自分で保存する)。

signal icon_selected(icon_id: String)
signal title_selected(title_id: String)
signal playmat_selected(mat_id: String)
signal emote_saved(ok: bool)

enum Tab { ICON, TITLE, PLAYMAT, EMOTE }

const TAB_LABELS: Array[String] = ["アイコン", "称号", "プレイマット", "エモート"]
const TAB_SIZE := Vector2(140, 46)
const TAB_GAP := 10
const ICON_COLUMNS := 6
const MAT_COLUMNS := 3
const GRID_GAP := 14
const TITLE_GAP := 8
## 縦画面(GameDesign.md 9章「縦画面」)。アカウント画面がパネルごと拡大して置くため、論理幅(480)に収める。
const PORTRAIT_TAB_SIZE := Vector2(96, 52)
const PORTRAIT_TAB_GAP := 6
const PORTRAIT_ICON_COLUMNS := 4
const PORTRAIT_MAT_COLUMNS := 2

var _tab_row: HBoxContainer
var _tab_buttons: Array[Button] = []
var _pages: Array[Control] = []
var _icon_grid: GridContainer
var _title_list: VBoxContainer
var _mat_grid: GridContainer
var _emote_page: EmoteSlotPage


func _ready() -> void:
	add_theme_constant_override("separation", GRID_GAP)
	_tab_row = HBoxContainer.new()
	_tab_row.add_theme_constant_override("separation", TAB_GAP)
	add_child(_tab_row)
	for i in TAB_LABELS.size():
		var button := CodedButton.make(TAB_LABELS[i], TAB_SIZE)
		button.toggle_mode = true
		button.pressed.connect(func() -> void: select_tab(i))
		_tab_row.add_child(button)
		_tab_buttons.append(button)

	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(body)
	_icon_grid = _grid(ICON_COLUMNS)
	_title_list = VBoxContainer.new()
	_title_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_list.add_theme_constant_override("separation", TITLE_GAP)
	_mat_grid = _grid(MAT_COLUMNS)
	_emote_page = EmoteSlotPage.new()
	_emote_page.saved.connect(func(ok: bool) -> void: emote_saved.emit(ok))
	_pages = [_scroll(_icon_grid), _scroll(_title_list), _scroll(_mat_grid), _emote_page]
	for page in _pages:
		page.anchor_right = 1.0
		page.anchor_bottom = 1.0
		body.add_child(page)
	select_tab(Tab.ICON)


func set_portrait(portrait: bool) -> void:
	_tab_row.add_theme_constant_override("separation", PORTRAIT_TAB_GAP if portrait else TAB_GAP)
	for button in _tab_buttons:
		button.custom_minimum_size = PORTRAIT_TAB_SIZE if portrait else TAB_SIZE
		# 縦は行の幅を4つで分ける(「プレイマット」が最小の幅では面の縁に触れるため)。
		button.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL if portrait else Control.SIZE_SHRINK_BEGIN
		)
	_icon_grid.columns = PORTRAIT_ICON_COLUMNS if portrait else ICON_COLUMNS
	_mat_grid.columns = PORTRAIT_MAT_COLUMNS if portrait else MAT_COLUMNS
	_emote_page.set_portrait(portrait)


func select_tab(index: int) -> void:
	for i in _tab_buttons.size():
		var active := i == index
		_tab_buttons[i].set_pressed_no_signal(active)
		# 選んでいるタブは真鍮の面(ショップ・図鑑の切り替えと同じ。文字の色だけでは選んだと読み取りにくい)。
		CodedButton.apply_styles(
			_tab_buttons[i], CodedButton.PRIMARY_ACTION_GROUP if active else CodedButton.WIDE_GROUP
		)
		_pages[i].visible = active


## 所有しているものを並べ直す。画面を開くたび・アカウントが変わるたびに呼ぶ。
func reload(icon_id: String, title_id: String, mat_id: String) -> void:
	_clear(_icon_grid)
	for id in AccountService.owned_icon_ids():
		var tile := IconTile.new(id)
		tile.pressed.connect(func() -> void: icon_selected.emit(id))
		_icon_grid.add_child(tile)
	_clear(_title_list)
	for id in _owned_title_ids():
		var row := TitleRow.new(id)
		row.pressed.connect(func() -> void: title_selected.emit(id))
		_title_list.add_child(row)
	_clear(_mat_grid)
	for id in AccountService.owned_playmat_ids():
		var tile := MatTile.new(id)
		tile.pressed.connect(func() -> void: playmat_selected.emit(id))
		_mat_grid.add_child(tile)
	_emote_page.reload()
	mark_selected(icon_id, title_id, mat_id)


func mark_selected(icon_id: String, title_id: String, mat_id: String) -> void:
	for tile in _icon_grid.get_children():
		_mark(tile, tile.get("icon_id") == icon_id)
	for row in _title_list.get_children():
		_mark(row, row.get("title_id") == title_id)
	for tile in _mat_grid.get_children():
		_mark(tile, tile.get("mat_id") == mat_id)


## 誰でも選べる初期の2つ + 所有を絞る称号(掲示板〈ラボ〉採用の「発案者」など)。
func _owned_title_ids() -> Array:
	var ids: Array = UserProfileLibrary.get_available_title_ids().duplicate()
	for id in AccountService.owned_titles():
		if not ids.has(id):
			ids.append(id)
	return ids


func _mark(node: Node, selected: bool) -> void:
	if node.is_queued_for_deletion():
		return
	node.set("is_selected", selected)
	(node as CanvasItem).queue_redraw()


func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", GRID_GAP)
	grid.add_theme_constant_override("v_separation", GRID_GAP)
	return grid


func _scroll(content: Control) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(scroll)
	scroll.add_child(content)
	return scroll


## アイコン1つ。対局の肖像のメダルと同じく、暗い円にアイコンを嵌めて真鍮の輪で囲む。
class IconTile:
	extends Button

	const TILE := 88.0
	const RING_INSET := 4.0
	const ICON_INSET := 8.0
	const RING_WIDTH := 2.0
	const SELECTED_RING_WIDTH := 3.0
	const HALO_GAP := 3.0
	const HALO_COLOR := Color(UiPalette.SAND_HI, 0.4)
	const SEGMENTS := 40

	var icon_id: String
	var is_selected := false

	func _init(p_icon_id: String) -> void:
		icon_id = p_icon_id
		flat = true
		custom_minimum_size = Vector2(TILE, TILE)
		tooltip_text = UserProfileLibrary.get_icon_name(p_icon_id)
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var ci := get_canvas_item()
		var center := size * 0.5
		var radius := minf(size.x, size.y) * 0.5 - RING_INSET
		UiKit.fill(ci, UiKit.ellipse(center, Vector2.ONE * radius, SEGMENTS), UiPalette.INK_900)
		var tex := UserProfileLibrary.get_icon_texture(icon_id)
		if tex != null:
			var r := radius - ICON_INSET
			draw_texture_rect(tex, Rect2(center - Vector2.ONE * r, Vector2.ONE * r * 2.0), false)
		if is_selected:
			UiKit.stroke(
				ci,
				UiKit.ellipse(center, Vector2.ONE * radius, SEGMENTS),
				UiPalette.SAND,
				SELECTED_RING_WIDTH
			)
			UiKit.stroke(
				ci,
				UiKit.ellipse(center, Vector2.ONE * (radius + HALO_GAP), SEGMENTS),
				HALO_COLOR,
				UiKit.LINE_MIN
			)
		else:
			UiKit.stroke_grad(
				ci,
				UiKit.ellipse(center, Vector2.ONE * radius, SEGMENTS),
				UiKit.rim_brass(1.0 if is_hovered() else 0.0),
				RING_WIDTH
			)


## 称号1行。
class TitleRow:
	extends Button

	const HEIGHT := 46
	const TEXT_X := 18.0
	const FONT_SIZE := UiPalette.T_BODY
	const BASELINE_OFFSET := 6.0

	var title_id: String
	var is_selected := false

	func _init(p_title_id: String) -> void:
		title_id = p_title_id
		flat = true
		custom_minimum_size = Vector2(0, HEIGHT)
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var rect := Rect2(Vector2.ZERO, size)
		UiKit.well(get_canvas_item(), rect)
		if is_selected:
			UiKit.stroke_grad(
				get_canvas_item(),
				UiKit.rr(rect, minf(rect.size.y * 0.5, UiKit.WELL_RADIUS_MAX)),
				UiKit.rim_color(UiPalette.SAND),
				UiKit.LINE_MIN
			)
		elif is_hovered():
			UiKit.stroke_grad(
				get_canvas_item(),
				UiKit.rr(rect, minf(rect.size.y * 0.5, UiKit.WELL_RADIUS_MAX)),
				UiKit.rim_brass(1.0),
				UiKit.LINE_MIN
			)
		var font := get_theme_default_font()
		var text := ("◆ " if is_selected else "    ") + UserProfileLibrary.get_title_name(title_id)
		var color := UiPalette.SAND if is_selected else UiPalette.IVORY
		draw_string(
			font,
			Vector2(TEXT_X, size.y * 0.5 + BASELINE_OFFSET),
			text,
			HORIZONTAL_ALIGNMENT_LEFT,
			-1,
			FONT_SIZE,
			color
		)


## プレイマット1枚。見本は盤面と同じ `PlaymatPaint` を通す(選ぶ絵と敷かれる絵を食い違わせない)。
class MatTile:
	extends Button

	const TILE := Vector2(196, 140)
	const LABEL_HEIGHT := 28.0
	const SWATCH_INSET := 5.0
	const FONT_SIZE := 16
	const LABEL_BASELINE := 6.0

	var mat_id: String
	var is_selected := false

	func _init(p_mat_id: String) -> void:
		mat_id = p_mat_id
		flat = true
		# 模様は矩形の外まで伸びる。見本でも必ず切り抜く(BoardTable と同じ理由)。
		clip_contents = true
		custom_minimum_size = TILE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func _draw() -> void:
		var swatch := Rect2(0, 0, size.x, size.y - LABEL_HEIGHT)
		draw_rect(swatch, UiPalette.INK_800)
		PlaymatPaint.draw_mat(self, swatch.grow(-SWATCH_INSET), mat_id)
		var border := UiPalette.BRASS_DEEP
		if is_selected:
			border = UiPalette.SAND
		elif is_hovered():
			border = UiPalette.GOLD
		draw_rect(swatch, border, false, 3.0 if is_selected else 1.4)
		var color := UiPalette.SAND if is_selected else UiPalette.IVORY
		draw_string(
			get_theme_default_font(),
			Vector2(0, size.y - LABEL_BASELINE),
			PlaymatLibrary.display_name(mat_id),
			HORIZONTAL_ALIGNMENT_CENTER,
			size.x,
			FONT_SIZE,
			color
		)
