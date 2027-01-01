class_name CardDeckListScreen
extends SandScreen
## 保存済みデッキの一覧(GameDesign.md 9章「デッキ一覧」)。**管理**(編集・削除・並び替え)と、
## **使うデッキを選ぶ**の2つを1つの画面で兼ねる。どちらも同じ並びを見せるためで、選ぶ側だけ別に作ると
## 片方の見た目が古くなる。
##
## 手前の砂でデッキを1つ選ぶと、奥の砂丘にその中身が立ち、黒い板がそのデッキにできることへ変わる。

signal back_pressed
signal create_requested
signal edit_requested(index: int)
signal deck_picked(index: int)
## 管理の「対局する」。
signal fight_requested(index: int)
## 「みんなのデッキ」(GameDesign.md 26章)を開く。
signal intros_requested
## 「用意されたデッキ」(GameDesign.md 18章)を開く。
signal ready_requested

enum Mode { MANAGE, PICK }

const TITLE := "デッキ"
const PICK_TITLE := "使うデッキを選ぶ"
const SORT := "並び替え"
const SORT_DONE := "並び替えを終える"
const INTRO := "みんなのデッキ"
const READY := "用意されたデッキ"
const EDIT := "編集する"
const CREATE := "新しく作る"
const FIGHT := "このデッキで対局"
const USE := "このデッキにする"
const PEEK := "%d枚を見る"
const DELETE := "削除"
const BATTLE := "対局する"
const SUMMARY := "平均コスト %.1f    砂時計 %d枚    砂術 %d枚"
const SHORT := "持っていないカードが%d枚入っています"
const EMPTY_NAME := "まだデッキがありません"
const EMPTY_NOTE := "%d枚を選んで自分のデッキを作れます"
const EMPTY_PICK_NOTE := "このまま戻ってもプリセットの「基本」で対局へ入れます"
const DELETE_TITLE := "デッキの削除"
const DELETE_NOTE := "「%s」を削除します。元に戻せません"
const KEEP := "やめる"

const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
const WORD_AT := Vector2(1228.0, 56.0)
const WORD_PX := 18
const WORD_GAP := 34.0
const PORTRAIT_WORD_AT := Vector2(692.0, 76.0)
const PORTRAIT_WORD_PX := 24
const PORTRAIT_WORD_GAP := 30.0
const PORTRAIT_REACH := Vector2(12.0, 26.0)
const NAME_AT := Vector2(56.0, 158.0)
const NAME_PX := 54
const NOTE_AT := Vector2(57.0, 196.0)
const NOTE_PX := 18
const PORTRAIT_NAME_AT := Vector2(32.0, 198.0)
const PORTRAIT_NAME_PX := 64
const PORTRAIT_NOTE_AT := Vector2(33.0, 246.0)
const PORTRAIT_NOTE_PX := 23
const NEWS_STEP := 1.6
## 板。下の端は手前の砂に埋まるので、字は見えている高さの中へ置く。
const PLANK := Rect2(44.0, 472.0, 812.0, 110.0)
const PLANK_TEXT := 84.0
const PLANK_PX := 46
const BATTLE_PLANK := Rect2(680.0, 472.0, 176.0, 110.0)
const PEEK_PLANK := Rect2(870.0, 472.0, 176.0, 110.0)
const DELETE_PLANK := Rect2(1060.0, 472.0, 176.0, 110.0)
const SIDE_PX := 19
const PORTRAIT_PLANK := Rect2(24.0, 734.0, 400.0, 140.0)
const PORTRAIT_PLANK_TEXT := 112.0
const PORTRAIT_PLANK_PX := 50
const PORTRAIT_BATTLE_PLANK := Rect2(300.0, 734.0, 124.0, 140.0)
const PORTRAIT_PEEK_PLANK := Rect2(434.0, 734.0, 146.0, 140.0)
const PORTRAIT_DELETE_PLANK := Rect2(590.0, 734.0, 106.0, 140.0)
const PORTRAIT_SIDE_PX := 23
## 「対局する」の左に、大きい板とのあいだを空ける幅。
const PLANK_GAP := 14.0
const PORTRAIT_PLANK_GAP := 10.0
## 横の小さい板が無いぶん、大きい板を伸ばす右端。
const PLANK_END := 1236.0
const PORTRAIT_PLANK_END := 696.0

var _mode := Mode.MANAGE
var _use_label := FIGHT
var _decks: Array = []
var _index := -1
var _sorting := false
var _pending_delete := -1
## サイトから届いた知らせ(1行)。
var _news := ""
var _back := SandWord.make_back(TITLE)
var _sort_word := SandWord.make(SORT, SandWord.On.NIGHT)
var _intro_word := SandWord.make(INTRO, SandWord.On.NIGHT)
var _ready_word := SandWord.make(READY, SandWord.On.NIGHT)
var _head := Control.new()
var _reader := CardReader.new()
var _dune: DeckDune
var _slots := DeckSlots.new()
var _plank := SandSlab.make("", PLANK.size, PLANK_PX, SandSlab.Kind.MAIN)
var _battle_plank := SandSlab.make(BATTLE, BATTLE_PLANK.size, SIDE_PX, SandSlab.Kind.SIDE)
var _peek_plank := SandSlab.make("", PEEK_PLANK.size, SIDE_PX, SandSlab.Kind.SIDE)
var _delete_plank := SandSlab.make(DELETE, DELETE_PLANK.size, SIDE_PX, SandSlab.Kind.SIDE)
var _peek := CardDeckPeek.new()
var _confirm: ConfirmModal


func _init() -> void:
	super(DeckDune.POSE)
	visible = false
	_dune = DeckDune.new(_view, _reader)
	_head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.draw.connect(_draw_head)
	for part: Control in [_head, _dune, _slots, _back, _sort_word, _intro_word, _ready_word]:
		face.add_child(part)
	add_child(_reader)


func _ready() -> void:
	EscClose.attach(self, _go_back)
	for plank: SandSlab in [_plank, _battle_plank, _peek_plank, _delete_plank]:
		_view.buried().add_child(plank)
	_back.pressed.connect(_go_back)
	_sort_word.pressed.connect(_sort.bind(true))
	_intro_word.pressed.connect(intros_requested.emit)
	_ready_word.pressed.connect(ready_requested.emit)
	_plank.pressed.connect(_act)
	_battle_plank.pressed.connect(func() -> void: fight_requested.emit(_index))
	_peek_plank.pressed.connect(_open_peek)
	_delete_plank.pressed.connect(_ask_delete)
	_slots.chosen.connect(_on_chosen)
	_slots.create_pressed.connect(_create)
	_slots.move_pressed.connect(_on_move_pressed)
	# モーダルは最後に足す(後から足した子ほど手前に描かれるため)。
	add_child(_peek)
	_confirm = ConfirmModal.new()
	add_child(_confirm)
	_confirm.confirmed.connect(_delete)
	apply_orientation(ScreenOrientation.is_portrait())


## 管理として開く。`stay` のときは、前に選んでいたデッキのまま(編集から戻ったとき)。
func open_manage(stay := false) -> void:
	_open(Mode.MANAGE, _index if stay and _index >= 0 else CardDeckSave.selected_index())


## 使うデッキを選ぶ。`use_label` は板の文言(押すと対局へ入るか、元の画面へ戻るか)。
func open_pick(use_label := FIGHT) -> void:
	_use_label = use_label
	_open(Mode.PICK, CardDeckSave.selected_index())


## 並べるだけ(`Main` がタイトルの裏で描くとき)。届いたデッキの知らせは1度しか出ないので、ここでは受け取らない。
func lay_out() -> void:
	_reload(CardDeckSave.selected_index())


func _open(mode: Mode, index: int) -> void:
	_peek.close()
	_mode = mode
	_sorting = false
	_news = ""
	_reload(index)
	_receive_from_site()


## 攻略サイトの「ゲームに追加」で届いたデッキを足し、1行で知らせる(GameDesign.md 32章)。
func _receive_from_site() -> void:
	await DeckInboxService.receive(NetSession.client, AccountSyncService.synced_uid())
	if not is_inside_tree():
		return
	var news := DeckInboxService.take_announcement()
	if news.is_empty():
		return
	_reload(_index)
	_news = news
	_head.queue_redraw()


# --- 表示 ---------------------------------------------------------------


func apply_orientation(to_portrait: bool) -> void:
	_peek.apply_orientation(to_portrait)
	super(to_portrait)


func _compose() -> void:
	if not is_node_ready():
		return
	if portrait:
		_back.place(PORTRAIT_BACK_AT, PORTRAIT_BACK_PX)
	else:
		_back.place(BACK_AT, BACK_PX)
	_dune.arrange(portrait)
	_slots.arrange(portrait)
	_dress()


## 保存を読み直して並べる。
func _reload(index: int) -> void:
	_decks = CardDeckSave.list_decks()
	_index = clampi(index, 0, _decks.size() - 1) if not _decks.is_empty() else -1
	var picking := _mode == Mode.PICK
	var uses_own := picking and CardDeckSave.selected_ready().is_empty()
	_slots.show_decks(_decks, _index, picking, CardDeckSave.selected_index() if uses_own else -1)
	_slots.sort_mode(_sorting)
	_dune.show_deck(_cards(), false)
	_dress()


func _deck() -> Dictionary:
	return _decks[_index] if _index >= 0 and _index < _decks.size() else {}


func _cards() -> Array:
	return _deck().get("cards", [])


## 「平均コスト 砂時計の枚数 砂術の枚数」の1行。
static func summary(cards: Array) -> String:
	var spells := cards.filter(func(card: CardData) -> bool: return card.is_spell).size()
	return SUMMARY % [DeckSlot.average(cards), cards.size() - spells, spells]


func _shortage() -> int:
	return int(_deck().get("shortage", 0))


## いま選んでいるデッキに合わせて、字と板を替える。
func _dress() -> void:
	var picking := _mode == Mode.PICK
	var none := _deck().is_empty()
	_back.label = PICK_TITLE if picking else TITLE
	_sort_word.visible = not picking and not _sorting and _decks.size() > 1
	_intro_word.visible = not picking and not _sorting
	_ready_word.visible = picking
	var at := PORTRAIT_WORD_AT if portrait else WORD_AT
	var px := PORTRAIT_WORD_PX if portrait else WORD_PX
	var reach := PORTRAIT_REACH if portrait else SandWord.REACH
	_ready_word.place(at, px, HORIZONTAL_ALIGNMENT_RIGHT, reach)
	_intro_word.place(at, px, HORIZONTAL_ALIGNMENT_RIGHT, reach)
	at.x = _intro_word.position.x - (PORTRAIT_WORD_GAP if portrait else WORD_GAP)
	_sort_word.place(at, px, HORIZONTAL_ALIGNMENT_RIGHT, reach)
	_plank.label = _action()
	_peek_plank.label = PEEK % _cards().size()
	_peek_plank.visible = not none and not _sorting
	_delete_plank.visible = _peek_plank.visible and not picking
	_battle_plank.visible = _delete_plank.visible
	_battle_plank.disabled = _shortage() > 0
	_place_planks()
	_head.queue_redraw()


## 板の文言。
func _action() -> String:
	if _sorting:
		return SORT_DONE
	if _deck().is_empty():
		return CREATE
	if _mode == Mode.PICK and _shortage() == 0:
		return _use_label
	return EDIT


func _place_planks() -> void:
	var main := PORTRAIT_PLANK if portrait else PLANK
	var peek := PORTRAIT_PEEK_PLANK if portrait else PEEK_PLANK
	var last := PORTRAIT_DELETE_PLANK if portrait else DELETE_PLANK
	var battle := PORTRAIT_BATTLE_PLANK if portrait else BATTLE_PLANK
	if not _peek_plank.visible:
		main.end.x = PORTRAIT_PLANK_END if portrait else PLANK_END
	elif not _delete_plank.visible:
		# 「削除」が無いぶん、隣の板を右端へ寄せて大きい板を伸ばす。
		var shift := last.end.x - peek.end.x
		peek.position.x += shift
		main.size.x += shift
	else:
		main.end.x = battle.position.x - (PORTRAIT_PLANK_GAP if portrait else PLANK_GAP)
	seat(_plank, main, PORTRAIT_PLANK_PX if portrait else PLANK_PX, portrait)
	seat(_battle_plank, battle, PORTRAIT_SIDE_PX if portrait else SIDE_PX, portrait)
	seat(_peek_plank, peek, PORTRAIT_SIDE_PX if portrait else SIDE_PX, portrait)
	seat(_delete_plank, last, PORTRAIT_SIDE_PX if portrait else SIDE_PX, portrait)


static func seat(plank: SandSlab, rect: Rect2, px: int, tall: bool) -> void:
	plank.position = rect.position
	plank.custom_minimum_size = rect.size
	plank.size = rect.size
	plank.font_size = px
	plank.text_height = PORTRAIT_PLANK_TEXT if tall else PLANK_TEXT
	plank.queue_redraw()


## 空に書くデッキの名前(「用意されたデッキ」と共用)。
static func draw_name(item: CanvasItem, title: String, tall: bool) -> void:
	var at := PORTRAIT_NAME_AT if tall else NAME_AT
	var room := ScreenOrientation.base_size().x - at.x * 2.0
	var color := SandPalette.today().text
	var px := PORTRAIT_NAME_PX if tall else NAME_PX
	SandText.line(item, title, at, px, color, HORIZONTAL_ALIGNMENT_LEFT, room)


## 名前と、空のときの案内・足りない枚数・届いた知らせ。
func _draw_head() -> void:
	var palette := SandPalette.today()
	var note_at := PORTRAIT_NOTE_AT if portrait else NOTE_AT
	var note_px := PORTRAIT_NOTE_PX if portrait else NOTE_PX
	var title := EMPTY_NAME
	var note := EMPTY_PICK_NOTE if _mode == Mode.PICK else EMPTY_NOTE % MatchState.DECK_SIZE
	var color := palette.soft
	if not _cards().is_empty():
		title = str(_deck()["name"])
		note = ""
		if _shortage() > 0:
			note = SHORT % _shortage()
			color = palette.accent
	var room := ScreenOrientation.base_size().x - note_at.x * 2.0
	draw_name(_head, title, portrait)
	if not note.is_empty():
		SandText.line(_head, note, note_at, note_px, color, HORIZONTAL_ALIGNMENT_LEFT, room)
	if not _news.is_empty():
		if not note.is_empty():
			note_at.y += note_px * NEWS_STEP
		SandText.line(
			_head, _news, note_at, note_px, palette.accent, HORIZONTAL_ALIGNMENT_LEFT, room
		)


# --- 操作 ---------------------------------------------------------------


## 並び替えの途中なら、まず並び替えを終える。
func _go_back() -> void:
	if _sorting:
		_sort(false)
	else:
		back_pressed.emit()


func _on_chosen(index: int) -> void:
	if index == _index:
		return
	_index = index
	_news = ""
	_slots.choose(index)
	_dune.show_deck(_cards(), true)
	_dress()


func _act() -> void:
	if _sorting:
		_sort(false)
	elif _deck().is_empty():
		_create()
	elif _mode == Mode.PICK and _shortage() == 0:
		deck_picked.emit(_index)
	else:
		edit_requested.emit(_index)


## 作り終えたら、作ったデッキ(`CardDeckSave.selected_index()`)を選んだ状態で戻る。
func _create() -> void:
	_index = -1
	create_requested.emit()


func _open_peek() -> void:
	_peek.open(str(_deck()["name"]), _cards())


func _sort(on: bool) -> void:
	_sorting = on
	_slots.sort_mode(on)
	_dress()


func _on_move_pressed(index: int, offset: int) -> void:
	CardDeckSave.move_deck(index, offset)
	_decks = CardDeckSave.list_decks()
	if _index == index or _index == index + offset:
		_index = index * 2 + offset - _index
	_slots.swap(index, index + offset)


func _ask_delete() -> void:
	_pending_delete = _index
	_confirm.open_confirm(DELETE_TITLE, DELETE_NOTE % _deck()["name"], "削除する", KEEP, true)


func _delete() -> void:
	var index := _pending_delete
	_pending_delete = -1
	if index < 0 or index >= _decks.size():
		return
	CardDeckSave.remove_deck(index)
	_decks = CardDeckSave.list_decks()
	_index = mini(index, _decks.size() - 1)
	_slots.vanish(index)
	_slots.choose(_index)
	_dune.show_deck(_cards(), true)
	_dress()
