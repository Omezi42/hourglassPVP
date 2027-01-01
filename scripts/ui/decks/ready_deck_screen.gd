class_name ReadyDeckScreen
extends SandScreen
## 用意されたデッキ(GameDesign.md 9章・18章)。弾の字か横に払って切り替え、選んだ1つの中身を砂丘に立てる。
## 自分のデッキの並び(`CardDeckListScreen`)には混ぜない。

signal back_pressed
signal deck_picked(id: String)

const TITLE := "用意されたデッキ"
const BASE_GROUP := "基本セット"
const COPY := "自分用に写す"
const COPIED := "写しました"
const COPIED_SHORT := "自分のデッキに写しました。%d枚足りません"
const COPIED_WHOLE := "自分のデッキに写しました"
const NAME_DROP := 12.0
const AIM_AT := Vector2(57.0, 198.0)
const AIM_PX := 21
const PORTRAIT_AIM_AT := Vector2(33.0, 248.0)
const PORTRAIT_AIM_PX := 27
## 縦では、太陽に重ならない幅で折る。
const PORTRAIT_AIM_ROOM := 410.0
const AIM_LEADING := 1.35
const TAB_RIGHT := Vector2(1228.0, 57.0)
const TAB_PX := 22
const TAB_GAP := 38.0
const PORTRAIT_TAB_AT := Vector2(360.0, 912.0)
const PORTRAIT_TAB_PX := 30
const PORTRAIT_TAB_GAP := 42.0
const PORTRAIT_PLANK := Rect2(24.0, 734.0, 334.0, 140.0)
const PORTRAIT_PLANK_PX := 32
const PORTRAIT_PEEK_PLANK := Rect2(368.0, 734.0, 152.0, 140.0)
const PORTRAIT_COPY_PLANK := Rect2(530.0, 734.0, 166.0, 140.0)

var _groups: Array[Dictionary] = []
var _group := 0
var _index := 0
var _news := ""
var _back := SandWord.make_back(TITLE)
var _head := Control.new()
var _reader := CardReader.new()
var _dune: DeckDune
var _slots := ReadySlots.new()
var _tabs: Array[SandWord] = []
var _swipe := SandSwipe.new(true)
var _plank := SandSlab.make("", CardDeckListScreen.PLANK.size, 0, SandSlab.Kind.MAIN)
var _peek_plank := SandSlab.make("", CardDeckListScreen.PEEK_PLANK.size, 0, SandSlab.Kind.SIDE)
var _copy_plank := SandSlab.make(COPY, CardDeckListScreen.DELETE_PLANK.size, 0, SandSlab.Kind.SIDE)
var _peek := CardDeckPeek.new()


func _init() -> void:
	super(DeckDune.POSE)
	visible = false
	_dune = DeckDune.new(_view, _reader)
	_dune.lent = true
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.draw.connect(_draw_head)
	for part: Control in [_head, _dune, _slots, _back]:
		face.add_child(part)
	add_child(_reader)


func _ready() -> void:
	EscClose.attach(self, back_pressed.emit)
	for plank: SandSlab in [_plank, _peek_plank, _copy_plank]:
		_view.buried().add_child(plank)
	_back.pressed.connect(back_pressed.emit)
	_plank.pressed.connect(func() -> void: deck_picked.emit(str(_row()["id"])))
	_peek_plank.pressed.connect(_open_peek)
	_copy_plank.pressed.connect(_copy)
	_slots.chosen.connect(_on_chosen)
	add_child(_peek)
	apply_orientation(ScreenOrientation.is_portrait())


## `ranked` のときは、ランクマッチで使えない弾のお試しを出さない。使うデッキに選んでいる1つから始める。
func open(use_label: String, ranked := false) -> void:
	_peek.close()
	_plank.label = use_label
	_groups = groups(ranked)
	_make_tabs()
	_group = 0
	_index = 0
	var used := str(CardDeckSave.selected_ready().get("id", ""))
	for i in _groups.size():
		var rows: Array = _groups[i]["rows"]
		for k in rows.size():
			if rows[k]["id"] == used:
				_group = i
				_index = k
	_show_group(0)


## 切り替えの単位。基本セットと、お試しのある弾(表に出てくる順)。
static func groups(ranked: bool) -> Array[Dictionary]:
	var made: Array[Dictionary] = [{"name": BASE_GROUP, "rows": _rows_of(CardPresetDecks.PRESETS)}]
	if ranked:
		return made
	var packs: Array[String] = []
	for row in CardPresetDecks.TRIALS:
		if not packs.has(row["pack"]):
			packs.append(row["pack"])
	for id in packs:
		var own := CardPresetDecks.TRIALS.filter(
			func(row: Dictionary) -> bool: return row["pack"] == id
		)
		made.append({"name": PackDefinition.load_pack(id).display_name, "rows": _rows_of(own)})
	return made


static func _rows_of(table: Array) -> Array:
	return table.map(
		func(row: Dictionary) -> Dictionary:
			return row.merged({"cards": CardPresetDecks.build(row["cards"])}, true)
	)


func _make_tabs() -> void:
	for word in _tabs:
		word.queue_free()
	_tabs.clear()
	if _groups.size() < 2:
		return
	for i in _groups.size():
		var word := SandWord.make(_groups[i]["name"], SandWord.On.NIGHT, false)
		word.quiet = true
		word.pressed.connect(_go_to.bind(i))
		face.add_child(word)
		_tabs.append(word)


# --- 表示 ---------------------------------------------------------------


func apply_orientation(to_portrait: bool) -> void:
	_peek.apply_orientation(to_portrait)
	super(to_portrait)


func _compose() -> void:
	if not is_node_ready():
		return
	if portrait:
		_back.place(CardDeckListScreen.PORTRAIT_BACK_AT, CardDeckListScreen.PORTRAIT_BACK_PX)
	else:
		_back.place(CardDeckListScreen.BACK_AT, CardDeckListScreen.BACK_PX)
	_dune.arrange(portrait)
	_slots.arrange(portrait)
	_place_planks()
	_dress()


func _row() -> Dictionary:
	return _groups[_group]["rows"][_index] if not _groups.is_empty() else {}


func _cards() -> Array:
	return _row().get("cards", [])


func _show_group(way: int) -> void:
	_news = ""
	_slots.show_group(_groups[_group]["rows"], _index, way)
	_dune.show_deck(_cards(), way != 0)
	_dress()


func _dress() -> void:
	_peek_plank.label = CardDeckListScreen.PEEK % _cards().size()
	_copy_plank.label = COPY if _news.is_empty() else COPIED
	_copy_plank.disabled = not _news.is_empty()
	_place_tabs()
	_head.queue_redraw()


func _place_tabs() -> void:
	var px := PORTRAIT_TAB_PX if portrait else TAB_PX
	var gap := PORTRAIT_TAB_GAP if portrait else TAB_GAP
	var wide := -gap
	for word in _tabs:
		wide += SandText.width_of(word.label, px) + gap
	var at := PORTRAIT_TAB_AT - Vector2(wide * 0.5, 0.0)
	if not portrait:
		at = TAB_RIGHT - Vector2(wide, 0.0)
	var reach := CardDeckListScreen.PORTRAIT_REACH if portrait else SandWord.REACH
	for i in _tabs.size():
		_tabs[i].on = SandWord.On.SAND if portrait else SandWord.On.NIGHT
		_tabs[i].chosen = i == _group
		_tabs[i].place(at, px, HORIZONTAL_ALIGNMENT_LEFT, reach)
		at.x += SandText.width_of(_tabs[i].label, px) + gap


func _place_planks() -> void:
	var side := CardDeckListScreen.PORTRAIT_SIDE_PX if portrait else CardDeckListScreen.SIDE_PX
	if portrait:
		CardDeckListScreen.seat(_plank, PORTRAIT_PLANK, PORTRAIT_PLANK_PX, true)
		CardDeckListScreen.seat(_peek_plank, PORTRAIT_PEEK_PLANK, side, true)
		CardDeckListScreen.seat(_copy_plank, PORTRAIT_COPY_PLANK, side, true)
		return
	var main_px := CardDeckListScreen.PLANK_PX
	CardDeckListScreen.seat(_plank, CardDeckListScreen.PLANK, main_px, false)
	CardDeckListScreen.seat(_peek_plank, CardDeckListScreen.PEEK_PLANK, side, false)
	CardDeckListScreen.seat(_copy_plank, CardDeckListScreen.DELETE_PLANK, side, false)


## 名前と狙い。写したあとは、狙いの代わりに写した知らせを出す。
func _draw_head() -> void:
	if _groups.is_empty():
		return
	var palette := SandPalette.today()
	CardDeckListScreen.draw_name(_head, str(_row()["name"]), portrait)
	var at := PORTRAIT_AIM_AT if portrait else AIM_AT
	var px := PORTRAIT_AIM_PX if portrait else AIM_PX
	var line := str(_row()["summary"]) if _news.is_empty() else _news
	var color := palette.text if _news.is_empty() else palette.accent
	var room := PORTRAIT_AIM_ROOM if portrait else ScreenOrientation.base_size().x - at.x * 2.0
	for row in SandText.paragraph(line, px, room):
		SandText.line(_head, row, at, px, color, HORIZONTAL_ALIGNMENT_LEFT, room)
		at.y += px * AIM_LEADING


# --- 操作 ---------------------------------------------------------------


## 手前の砂の上を横に払うと、隣の弾へ送る。並んだデッキの上から払えるように、入口より先に読む。
func _input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not is_visible_in_tree() or _peek.visible:
		return
	if (
		(event as InputEventMouseButton).pressed
		and not _slots.get_global_rect().has_point((event as InputEventMouseButton).position)
	):
		return
	var way := _swipe.feed(event)
	if way != 0:
		_go_to(_group + way)


func _go_to(group: int) -> void:
	if group == _group or group < 0 or group >= _groups.size():
		return
	var way := signi(group - _group)
	_group = group
	_index = 0
	_show_group(way)


func _on_chosen(index: int) -> void:
	if index == _index:
		return
	_index = index
	_news = ""
	_slots.choose(index)
	_dune.show_deck(_cards(), true)
	_dress()


func _open_peek() -> void:
	_peek.open(str(_row()["name"]), _cards())


## 自分のデッキに1つ足す。使うデッキは替えない(初めての1つを写しただけで、足りないデッキが使うデッキにならないように)。
func _copy() -> void:
	var used := CardDeckSave.selected_ready()
	CardDeckSave.add_deck(str(_row()["name"]), _cards())
	if not used.is_empty():
		UiState.set_ready_deck(used["id"])
	var lacking := CardDeckSave.shortage(_cards())
	_news = COPIED_SHORT % lacking if lacking > 0 else COPIED_WHOLE
	_dress()
