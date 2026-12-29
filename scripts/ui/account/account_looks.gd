class_name AccountLooks
extends Control
## アカウント画面の空の右(GameDesign.md 14章)。「アイコン / 称号 / プレイマット / エモート」を字で選び、
## 所有しているものだけを並べる。保存は画面側が持つ。

signal icon_picked(id: String)
signal title_picked(id: String)
signal mat_picked(id: String)
## エモートを1つ選んだ(まだ何も入れ替わっていない)。
signal emote_held(id: String)
## 対局で出す4つが替わった。
signal emotes_changed(slots: Array[String])

enum Tab { ICON, TITLE, PLAYMAT, EMOTE }

const TABS: Array[String] = ["アイコン", "称号", "プレイマット", "エモート"]
const IN_MATCH := "対局で出せる4つ"
const SPARE := "ほかに持っているエモート"
const SWAP_SECONDS := 0.2
const SWAP_RISE := 1.06

var tab := Tab.ICON
var _plan := Plan.new()
var _icon := ""
var _title := ""
var _mat := ""
## 対局で出す4つ、そのあとに残りの所有しているもの。
var _emotes: Array[String] = []
var _held := ""
var _choice: SandChoice
var _scroll := ScrollContainer.new()
var _field := Control.new()
var _captions := PaintedShape.new(_paint_captions)
var _pieces: Array[GoodPiece] = []
var _words: Array[SandWord] = []
var _swap: Tween


## 横と縦の座標の組。
class Plan:
	extends RefCounted
	var tabs_at := Vector2(664.0, 116.0)
	var tabs_px := 18
	var tabs_unit := 1.2
	var area := Rect2(656.0, 146.0, 580.0, 282.0)
	var icon_cell := Vector2(81.0, 88.0)
	var icon := Vector2(74.0, 74.0)
	var mat_cell := Vector2(190.0, 116.0)
	var mat := Vector2(172.0, 66.0)
	var mat_px := 15
	var emote_cell := Vector2(285.0, 58.0)
	var emote := Vector2(268.0, 42.0)
	var emote_px := 17
	var title_row := 50.0
	var title_px := 24
	var caption_px := 15
	var caption_row := 32.0
	var reach := Vector2(12.0, 12.0)


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.tabs_at = Vector2(40.0, 432.0)
	plan.tabs_px = 26
	plan.tabs_unit = 1.55
	plan.area = Rect2(24.0, 478.0, 680.0, 276.0)
	plan.icon_cell = Vector2(132.0, 118.0)
	plan.icon = Vector2(100.0, 100.0)
	plan.mat_cell = Vector2(332.0, 158.0)
	plan.mat = Vector2(306.0, 96.0)
	plan.mat_px = 22
	plan.emote_cell = Vector2(332.0, 86.0)
	plan.emote = Vector2(312.0, 66.0)
	plan.emote_px = 23
	plan.title_row = 74.0
	plan.title_px = 32
	plan.caption_px = 22
	plan.caption_row = 44.0
	plan.reach = Vector2(12.0, 20.0)
	return plan


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_field.mouse_filter = Control.MOUSE_FILTER_PASS
	_field.add_child(_captions)
	_scroll.add_child(_field)
	add_child(_scroll)
	TouchScroll.enable(_scroll)


func compose(portrait: bool) -> void:
	_plan = _portrait_plan() if portrait else Plan.new()
	_scroll.position = _plan.area.position
	_scroll.size = _plan.area.size
	SandScroll.dress(_scroll, 1.0, true)
	if _choice != null:
		_choice.queue_free()
	var room := _plan.area.end.x - _plan.tabs_at.x
	_choice = SandChoice.new(TABS, tab, _plan.tabs_px, room, _plan.tabs_unit)
	_choice.position = _plan.tabs_at - Vector2(0.0, SandChoice.row() * 0.5)
	_choice.picked.connect(show_tab)
	add_child(_choice)
	_fill()


## 所有しているものを並べ直す。画面を開くたび・アカウントが変わるたびに呼ぶ。
func reload(icon_id: String, title_id: String, mat_id: String) -> void:
	_icon = icon_id
	_title = title_id
	_mat = mat_id
	_emotes = AccountService.emote_slots()
	for id in AccountService.owned_emote_ids():
		if not _emotes.has(id):
			_emotes.append(id)
	_held = ""
	_fill()


func show_tab(index: int) -> void:
	tab = index as Tab
	_choice.chosen = index
	_held = ""
	_scroll.scroll_vertical = 0
	_fill()


func _fill() -> void:
	for piece in _pieces:
		piece.queue_free()
	for word in _words:
		word.queue_free()
	_pieces.clear()
	_words.clear()
	if _swap != null and _swap.is_valid():
		_swap.kill()
	match tab:
		Tab.ICON:
			_lay_goods(
				ShopCatalog.Kind.ICON, AccountService.owned_icon_ids(), _plan.icon_cell, _icon
			)
		Tab.TITLE:
			_lay_titles()
		Tab.PLAYMAT:
			var ids := AccountService.owned_playmat_ids()
			_lay_goods(ShopCatalog.Kind.PLAYMAT, ids, _plan.mat_cell, _mat)
		Tab.EMOTE:
			_lay_emotes()
	_captions.visible = tab == Tab.EMOTE
	_captions.repaint()


func _add_piece(kind: ShopCatalog.Kind, id: String, cell: Vector2, picture: Vector2) -> GoodPiece:
	var piece := GoodPiece.new(kind, id)
	piece.on = SandWord.On.NIGHT
	piece.mouse_filter = Control.MOUSE_FILTER_PASS
	_field.add_child(piece)
	_pieces.append(piece)
	piece.fit(cell, picture, _plan.emote_px if kind == ShopCatalog.Kind.EMOTE else _plan.mat_px)
	return piece


func _lay_goods(kind: ShopCatalog.Kind, ids: Array, cell: Vector2, chosen: String) -> void:
	var mat := kind == ShopCatalog.Kind.PLAYMAT
	var columns := floori(_plan.area.size.x / cell.x)
	for i in ids.size():
		var id: String = ids[i]
		var piece := _add_piece(kind, id, cell, _plan.mat if mat else _plan.icon)
		piece.position = Vector2(i % columns, floori(i / float(columns))) * cell
		if mat:
			piece.caption = PlaymatLibrary.display_name(id)
		piece.choose(id == chosen, false)
		piece.pressed.connect(_pick_good.bind(kind, id))
	var rows := ceili(ids.size() / float(columns))
	_field.custom_minimum_size = Vector2(columns, rows) * cell
	_show_row.call_deferred(floori(ids.find(chosen) / float(columns)) * cell.y, cell.y)


## 選んでいるものが下の段にあるときは、見える所まで送っておく。
func _show_row(top: float, tall: float) -> void:
	if not is_inside_tree():
		return
	# 送れる長さは、中身を並べ終えた次のコマに決まる。
	await get_tree().process_frame
	_scroll.scroll_vertical = maxi(ceili(top + tall - _scroll.size.y), 0)


func _pick_good(kind: ShopCatalog.Kind, id: String) -> void:
	if id == (_mat if kind == ShopCatalog.Kind.PLAYMAT else _icon):
		return
	for piece in _pieces:
		piece.choose(piece.id == id)
	if kind == ShopCatalog.Kind.PLAYMAT:
		_mat = id
		mat_picked.emit(id)
	else:
		_icon = id
		icon_picked.emit(id)


func _lay_titles() -> void:
	var ids: Array = UserProfileLibrary.get_available_title_ids()
	for id in AccountService.owned_titles():
		if not ids.has(id):
			ids.append(id)
	for i in ids.size():
		var id: String = ids[i]
		var word := SandWord.make(UserProfileLibrary.get_title_name(id), SandWord.On.NIGHT, false)
		var foot := (i + 0.5) * _plan.title_row + _plan.title_px * SandWord.BASELINE
		word.mouse_filter = Control.MOUSE_FILTER_PASS
		word.place(Vector2(8.0, foot), _plan.title_px, HORIZONTAL_ALIGNMENT_LEFT, _plan.reach)
		word.quiet = true
		word.chosen = id == _title
		word.pressed.connect(_pick_title.bind(id, word))
		_field.add_child(word)
		_words.append(word)
	_field.custom_minimum_size = Vector2(_plan.area.size.x * 0.9, ids.size() * _plan.title_row)


func _pick_title(id: String, picked: SandWord) -> void:
	if id == _title:
		return
	_title = id
	for word in _words:
		word.chosen = word == picked
	title_picked.emit(id)


# ---------------------------------------------------------------- エモート


func _lay_emotes() -> void:
	for id in _emotes:
		var piece := _add_piece(ShopCatalog.Kind.EMOTE, id, _plan.emote_cell, _plan.emote)
		piece.pressed.connect(_pick_emote.bind(id))
		piece.position = _emote_at(_emotes.find(id))
		piece.choose(id == _held, false)
	var last := _emote_at(_emotes.size() - 1)
	_field.custom_minimum_size = Vector2(_plan.emote_cell.x * 2.0, last.y + _plan.emote_cell.y)


func _emote_at(index: int) -> Vector2:
	var at := Vector2(index % 2, floori(index / 2.0)) * _plan.emote_cell
	at.y += _plan.caption_row * (1.0 if index < EmoteLibrary.SLOT_COUNT else 2.0)
	return at


## 1つ押してから別の1つを押すと、2つの場所が入れ替わる。もう一度同じものを押すと、選ぶのをやめる。
func _pick_emote(id: String) -> void:
	if _held.is_empty() or not _swaps(_held, id):
		_held = "" if _held == id else id
		for piece in _pieces:
			piece.choose(piece.id == _held)
		if not _held.is_empty():
			emote_held.emit(_held)
		return
	var from := _emotes.find(_held)
	var to := _emotes.find(id)
	_emotes[from] = id
	_emotes[to] = _held
	_held = ""
	_glide()
	emotes_changed.emit(_emotes.slice(0, EmoteLibrary.SLOT_COUNT))


## 入れ替える意味があるのは、少なくとも片方が対局で出す4つにあるとき。
func _swaps(one: String, other: String) -> bool:
	var least := mini(_emotes.find(one), _emotes.find(other))
	return one != other and least < EmoteLibrary.SLOT_COUNT


func _glide() -> void:
	if _swap != null and _swap.is_valid():
		_swap.kill()
	_swap = create_tween().set_parallel(true).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	for piece in _pieces:
		piece.choose(false)
		var goal := _emote_at(_emotes.find(piece.id))
		if not piece.position.is_equal_approx(goal):
			piece.move_to_front()
			_swap.tween_property(piece, "position", goal, SWAP_SECONDS)


func _paint_captions(shape: PaintedShape) -> void:
	var soft := SandPalette.today().soft
	var foot := _plan.caption_row * 0.5 + _plan.caption_px * SandWord.BASELINE
	SandText.line(shape, IN_MATCH, Vector2(8.0, foot), _plan.caption_px, soft)
	if _emotes.size() > EmoteLibrary.SLOT_COUNT:
		var second := _emote_at(EmoteLibrary.SLOT_COUNT).y - _plan.caption_row + foot
		SandText.line(shape, SPARE, Vector2(8.0, second), _plan.caption_px, soft)
