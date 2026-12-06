class_name CardListScreen
extends Control
## 砂時計図鑑(GameDesign.md 9章)。**机に開いた見開きの本**として、左のページに一覧、
## 右のページに選んだ1枚の解説を置く。カードを並べるだけの表ではなく、
## 集めたものを綴じておく場所として作る。

signal back_pressed

## 並び順(GameDesign.md 9章)。既定はコスト順で、押すたびに追加順・テーマ順へ順に切り替わる。
enum Order { COST, POOL, THEME }

const ORDER_LABELS := {Order.COST: "コスト順", Order.POOL: "追加順", Order.THEME: "テーマ順"}
const SCREEN_SIZE := Vector2(1280, 720)
const COLUMNS := 3
const SCROLLBAR_WIDTH := 14.0
## 一覧を敷く範囲(左のページの内側)。見出しと丁付けのぶんを上下へ空ける。
const INDEX_RECT := Rect2(
	AlmanacBook.LEFT_PAGE.position.x + 16,
	AlmanacBook.LEFT_PAGE.position.y + 52,
	AlmanacBook.LEFT_PAGE.size.x - 32,
	AlmanacBook.LEFT_PAGE.size.y - 84
)
## 解説を置く範囲(右のページの内側)。
const PAGE_RECT := Rect2(
	AlmanacBook.RIGHT_PAGE.position.x + 26,
	AlmanacBook.RIGHT_PAGE.position.y + 24,
	AlmanacBook.RIGHT_PAGE.size.x - 52,
	AlmanacBook.RIGHT_PAGE.size.y - 56
)
## 本の外に置く操作。**紙面へ操作を載せない**(GameDesign.md 9章)。
## 戻るボタンの見た目。共通ヘッダー(`ScreenHeader`)と同じ左向きの五角形にする。
const BACK_GROUP := "back_nav"
const ORDER_WIDTH := 212.0
const BACK_RECT := Rect2(24, 28, 96, 42)
const ORDER_RECT := Rect2(SCREEN_SIZE.x - 24 - ORDER_WIDTH, 28, ORDER_WIDTH, 42)
## 「生成する」(GameDesign.md 15章)。本の外、並び替えの左に置く(縦は解説を出している間だけ並び替えの位置へ)。
const CRAFT_WIDTH := 160.0
const CRAFT_RECT := Rect2(ORDER_RECT.position.x - 12 - CRAFT_WIDTH, 28, CRAFT_WIDTH, 42)
const HEADING_FONT := UiPalette.T_HEAD
const COUNT_FONT := UiPalette.T_BODY

## 縦画面(GameDesign.md 9章「縦画面」)。1ページの本へ一覧と解説を切り替えて載せる(デッキ編集の在庫棚と同じ)。
## 一覧の札は2列・1.6倍、解説のページは細く組んで1.4倍にする。
const PORTRAIT_SCREEN := Vector2(720, 1280)
const PORTRAIT_BACK_RECT := Rect2(24, 22, 140, 64)
const PORTRAIT_ORDER_RECT := Rect2(PORTRAIT_SCREEN.x - 24 - 300, 22, 300, 64)
const PORTRAIT_TAB_RECT := Rect2(24, 104, 672, 72)
const PORTRAIT_TAB_GAP := 12.0
const PORTRAIT_BUTTON_FONT := 26
const PORTRAIT_COLUMNS := 2
const PORTRAIT_ENTRY_ZOOM := 1.6
const PORTRAIT_HEADING_FONT := 34
const PORTRAIT_COUNT_FONT := 24
const PORTRAIT_HEADING_DROP := 64.0
const PORTRAIT_PAGE_SCALE := 1.4
const PORTRAIT_PAGE_INSET := Vector2(20, 24)
const TAB_GROUP := "wide_text"

var _page: AlmanacPage
var _keyword_popup: KeywordPopup
var _views: Array[AlmanacEntry] = []
var _stack: VBoxContainer
var _grids: Array[GridContainer] = []
var _headings: Array[AlmanacThemeHeading] = []
var _selected: CardData
var _order_button: Button
var _craft_button: Button
var _craft: CraftModal
var _order: Order = Order.COST
var _collected: Vector2i = Vector2i.ZERO
var _font: Font
var _heading: Control
var _book: AlmanacBook
var _back: Button
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _portrait := false
## 縦で一覧を出しているか(false なら解説)。
var _show_index := true


func _ready() -> void:
	_font = get_theme_default_font()
	if _font == null:
		_font = ThemeDB.fallback_font
	_build()
	# 開いた直後に解説が空のまま置かれないよう、先頭のカードを選んでおく。
	if not _views.is_empty():
		_select(_views[0].card)


## 画面を開くたびにMainが呼ぶ。**所有状況(カードセットの購入等)は画面の外で
## 変わるため**、`_ready()`で一度だけ数えた収集数・ロック表示を開くたびに
## 数え直す。これが無いと、購入した直後にこの画面を開いてもロックが外れず、
## アプリを再読み込みするまで反映されない(実際にそうなっていた)。
func open() -> void:
	_collected = AccountService.collected_card_counts()
	if _heading != null:
		_heading.queue_redraw()
	_fill_grid()


func _build() -> void:
	_book = AlmanacBook.new()
	add_child(_book)

	# 戻るの見た目は共通ヘッダーと揃える(GameDesign.md 9章)。この画面は本・工房の
	# 紙面へ操作を載せないためヘッダーを持たないが、**ボタンの形まで別にすると
	# 画面ごとに戻り方が違って見える**。
	var back := CodedButton.make_in_group("戻る", BACK_RECT.size, BACK_GROUP)
	back.position = BACK_RECT.position
	back.pressed.connect(func() -> void: back_pressed.emit())
	add_child(back)
	_back = back
	_order_button = CodedButton.make("並び替え:%s" % ORDER_LABELS[_order], ORDER_RECT.size)
	_order_button.position = ORDER_RECT.position
	_order_button.pressed.connect(_on_order_pressed)
	add_child(_order_button)
	_craft_button = CodedButton.make("生成する", CRAFT_RECT.size)
	_craft_button.position = CRAFT_RECT.position
	_craft_button.pressed.connect(func() -> void: _craft.open(_selected))
	add_child(_craft_button)

	var heading := Control.new()
	heading.mouse_filter = Control.MOUSE_FILTER_IGNORE
	heading.size = SCREEN_SIZE
	heading.draw.connect(_draw_heading)
	add_child(heading)
	_heading = heading

	var scroll := ScrollContainer.new()
	scroll.position = INDEX_RECT.position
	scroll.size = INDEX_RECT.size
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(scroll)
	add_child(scroll)
	_scroll = scroll
	_stack = VBoxContainer.new()
	_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_stack)
	_fill_grid()

	_page = AlmanacPage.new()
	_page.position = PAGE_RECT.position
	_page.custom_minimum_size = PAGE_RECT.size
	_page.size = PAGE_RECT.size
	add_child(_page)

	# 語を押すとその意味を引ける(GameDesign.md 17章)。全画面へ暗幕を敷くため、
	# ページではなく画面側が持つ。
	_keyword_popup = KeywordPopup.new()
	add_child(_keyword_popup)
	_page.keyword_pressed.connect(func(entry: Dictionary) -> void: _keyword_popup.open(entry))
	_craft = CraftModal.new()
	_craft.crafted.connect(_on_crafted)
	add_child(_craft)

	for label in ["一覧", "解説"]:
		var tab := CodedButton.make_in_group(label, Vector2(160, 64), TAB_GROUP)
		tab.visible = false
		tab.pressed.connect(_select_tab.bind(label == "一覧"))
		add_child(tab)
		_tab_buttons.append(tab)
	# ポップは最後の子に置く(後から足した子ほど手前に描かれるため)。
	move_child(_keyword_popup, -1)


## 縦横が変わったときに `Main` から呼ばれる(Architecture.md 4.7節)。選んでいるカードと並び順は保つ。
func apply_orientation(portrait: bool) -> void:
	_portrait = portrait
	if _book == null:
		return
	_book.portrait = portrait
	_heading.size = _book.size
	var font := PORTRAIT_BUTTON_FONT if portrait else 0
	_place(_back, PORTRAIT_BACK_RECT if portrait else BACK_RECT, font)
	_place(_order_button, PORTRAIT_ORDER_RECT if portrait else ORDER_RECT, font)
	_place(_craft_button, PORTRAIT_ORDER_RECT if portrait else CRAFT_RECT, font)
	var tab_w := (PORTRAIT_TAB_RECT.size.x - PORTRAIT_TAB_GAP) * 0.5
	for i in _tab_buttons.size():
		var at := PORTRAIT_TAB_RECT.position + Vector2((tab_w + PORTRAIT_TAB_GAP) * i, 0.0)
		_place(_tab_buttons[i], Rect2(at, Vector2(tab_w, PORTRAIT_TAB_RECT.size.y)), font)
	var index := _index_rect()
	_scroll.position = index.position
	_scroll.size = index.size
	var columns := PORTRAIT_COLUMNS if portrait else COLUMNS
	var zoom := PORTRAIT_ENTRY_ZOOM if portrait else 1.0
	for grid in _grids:
		_style_grid(grid)
	for heading in _headings:
		heading.zoom = zoom
	for view in _views:
		view.zoom = zoom
	if portrait:
		var page := AlmanacBook.PORTRAIT_PAGE.grow_individual(
			-PORTRAIT_PAGE_INSET.x,
			-PORTRAIT_PAGE_INSET.y,
			-PORTRAIT_PAGE_INSET.x,
			-PORTRAIT_PAGE_INSET.y
		)
		_page.position = page.position
		_page.set_page(page.size / PORTRAIT_PAGE_SCALE, PORTRAIT_PAGE_SCALE)
	else:
		_page.position = PAGE_RECT.position
		_page.set_page(PAGE_RECT.size, 1.0)
	_select_tab(_show_index)


## 縦で一覧と解説を切り替える。横では両方を出す。
func _select_tab(index: bool) -> void:
	_show_index = index
	_scroll.visible = index or not _portrait
	_heading.visible = index or not _portrait
	_page.visible = not index or not _portrait
	_order_button.visible = index or not _portrait
	_update_craft_button()
	for i in _tab_buttons.size():
		_tab_buttons[i].visible = _portrait
		var active: bool = (i == 0) == index
		CodedButton.apply_styles(
			_tab_buttons[i], CodedButton.PRIMARY_ACTION_GROUP if active else TAB_GROUP
		)
	_heading.queue_redraw()


## 一覧を敷く範囲。縦は1ページの内側で、見出しのぶんを上へ空ける。
func _index_rect() -> Rect2:
	if not _portrait:
		return INDEX_RECT
	var page := AlmanacBook.PORTRAIT_PAGE
	return Rect2(
		page.position.x + 16,
		page.position.y + PORTRAIT_HEADING_DROP + 12,
		page.size.x - 32,
		page.size.y - PORTRAIT_HEADING_DROP - 28
	)


func _place(button: Control, rect: Rect2, font: int) -> void:
	button.custom_minimum_size = rect.size
	button.size = rect.size
	button.position = rect.position
	if font > 0:
		button.add_theme_font_size_override("font_size", font)
	else:
		button.remove_theme_font_size_override("font_size")


## 見出しと丁付けは紙へ直に刷る(枠を持つUI部品にしない)。
## **本より手前に描く独立したノードへ置く**——`Control._draw()` は自分の子より
## 背面に描かれるため、画面側で描くと本の紙に隠れて何も見えない(実際にそうなった)。
func _draw_heading() -> void:
	var page := AlmanacBook.PORTRAIT_PAGE if _portrait else AlmanacBook.LEFT_PAGE
	var baseline := PORTRAIT_HEADING_DROP - 14.0 if _portrait else 42.0
	_heading.draw_string(
		_font,
		Vector2(page.position.x + 16, page.position.y + baseline),
		"砂 時 計 図 鑑",
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		PORTRAIT_HEADING_FONT if _portrait else HEADING_FONT,
		AlmanacEntry.INK
	)
	_heading.draw_string(
		_font,
		Vector2(page.end.x - 216, page.position.y + baseline),
		"収集 %d / %d" % [_collected.x, _collected.y],
		HORIZONTAL_ALIGNMENT_RIGHT,
		200,
		PORTRAIT_COUNT_FONT if _portrait else COUNT_FONT,
		AlmanacEntry.INK_SOFT
	)
	var rule_y := baseline + 10.0
	_draw_rule(Vector2(page.position.x + 16, page.position.y + rule_y), page.size.x - 32)


## 飾り罫。両端へ菱形を置いた1本線。
func _draw_rule(at: Vector2, width: float) -> void:
	_heading.draw_line(
		at + Vector2(8, 0), at + Vector2(width - 8, 0), Color(UiPalette.BRASS_DEEP, 0.6), 1.4
	)
	for x in [at.x + 2.0, at.x + width - 2.0]:
		var c := Vector2(x, at.y)
		ShapePaint.colored_polygon(
			_heading.get_canvas_item(),
			PackedVector2Array(
				[c + Vector2(0, -4), c + Vector2(4, 0), c + Vector2(0, 4), c + Vector2(-4, 0)]
			),
			Color(UiPalette.BRASS_DEEP, 0.8)
		)


## 一覧の幅から列の間隔を割り出す。縦のスクロールバーぶんを引いておく。
static func _h_separation(width: float, columns: int, zoom: float) -> int:
	var usable := width - SCROLLBAR_WIDTH - columns * AlmanacEntry.CELL_SIZE.x * zoom
	return maxi(int(usable / float(columns - 1)), 0)


## 外から1枚を選んで開く(ホームの「今日のカード」)。縦では解説のページへめくる。
func show_card(card: CardData) -> void:
	_select(card)


func _select(card: CardData) -> void:
	# 縦では一覧の札を押したら解説のページへめくる(開いたときに先頭を選んでおく分では切り替えない)。
	if _portrait and _selected != null and _show_index:
		_select_tab(false)
	_selected = card
	for view in _views:
		view.selected = view.card == card
		view.queue_redraw()
	_page.show_card(card)
	_update_craft_button()


## 生成できるカード(公開済みの弾のカードで、上限まで持っていない)を選んでいるときだけ出す。
func _update_craft_button() -> void:
	if _craft_button == null:
		return
	var can := (
		CraftModal.craftable(_selected)
		and AccountService.card_count(_selected.id) < CardOwnership.cap(_selected)
	)
	_craft_button.visible = can and (not _show_index or not _portrait)


func _on_crafted(card: CardData) -> void:
	open()
	_select(card)


## 列の数と間隔を、いまの向きと一覧の幅へ合わせる。
func _style_grid(grid: GridContainer) -> void:
	var columns := PORTRAIT_COLUMNS if _portrait else COLUMNS
	var zoom := PORTRAIT_ENTRY_ZOOM if _portrait else 1.0
	grid.columns = columns
	grid.add_theme_constant_override(
		"h_separation", _h_separation(_index_rect().size.x, columns, zoom)
	)
	grid.add_theme_constant_override("v_separation", 2)


## いま選んでいる並び順でカードを並べ直す。選択中のカードは並びが変わっても保つ。
func _fill_grid() -> void:
	# **remove_child してから解放する。**queue_free() だけだとフレームの終わりまで
	# 子として残り、並べ直したカードがその後ろへ付いて並び順が1フレーム崩れる。
	for child in _stack.get_children():
		_stack.remove_child(child)
		child.queue_free()
	_grids.clear()
	_headings.clear()
	_views.clear()
	var number := 1
	for section in _sections():
		var cards: Array[CardData] = section["cards"]
		if section.has("name"):
			_stack.add_child(_make_heading(section["name"], cards))
		var grid := GridContainer.new()
		_style_grid(grid)
		_stack.add_child(grid)
		_grids.append(grid)
		for card in cards:
			var view := AlmanacEntry.new()
			view.zoom = PORTRAIT_ENTRY_ZOOM if _portrait else 1.0
			grid.add_child(view)
			view.show_card(card, number)
			view.locked = AccountService.card_count(card.id) == 0
			view.selected = card == _selected
			view.pressed.connect(_select)
			_views.append(view)
			number += 1


## 一覧の区切り。コスト順・追加順は1つの束、テーマ順はテーマごとに見出しを付けた束(GameDesign.md 9章)。
func _sections() -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	if _order != Order.THEME:
		sections.append({"cards": _cards_in_order()})
		return sections
	for group in AlmanacGroups.by_theme(CardLibrary.all_cards()):
		sections.append(group)
	return sections


func _make_heading(theme_name: String, cards: Array[CardData]) -> AlmanacThemeHeading:
	var heading := AlmanacThemeHeading.new()
	heading.zoom = PORTRAIT_ENTRY_ZOOM if _portrait else 1.0
	var owned := AlmanacGroups.owned_kinds(
		cards, func(card: CardData) -> int: return AccountService.card_count(card.id)
	)
	heading.show_theme(theme_name, owned, cards.size())
	_headings.append(heading)
	return heading


func _cards_in_order() -> Array[CardData]:
	match _order:
		Order.POOL:
			return CardLibrary.sorted_by_pool_index()
		_:
			return CardLibrary.sorted_by_cost()


func _on_order_pressed() -> void:
	_order = ((_order + 1) % Order.size()) as Order
	_order_button.text = "並び替え:%s" % ORDER_LABELS[_order]
	_fill_grid()
