class_name DeckFlow
extends RefCounted
## デッキの画面の行き来(Architecture.md 4.5節)。`Main` の行数の上限のための切り出し。
## 一覧 → 編集 / みんなのデッキ → 1件と、対局の前に使うデッキを選ぶ往復を持つ。

## デッキ一覧。管理と、対局前のデッキ選択の両方をこの1画面が兼ねる。
var list_screen: CardDeckListScreen:
	get:
		if list_screen == null:
			list_screen = CardDeckListScreen.new()
			_main._add_screen(list_screen)
			list_screen.back_pressed.connect(_leave_list)
			list_screen.create_requested.connect(_create)
			list_screen.edit_requested.connect(edit)
			list_screen.deck_picked.connect(_on_picked)
			list_screen.intros_requested.connect(_open_intros)
		return list_screen
var editor_screen: CardDeckEditorScreen:
	get:
		if editor_screen == null:
			editor_screen = CardDeckEditorScreen.new()
			_main._add_screen(editor_screen)
			editor_screen.back_pressed.connect(_back_to_list)
			editor_screen.shop_requested.connect(_open_shop)
		return editor_screen
## みんなのデッキ(GameDesign.md 26章)の一覧と1件。
var intro_list_screen: IntroListScreen:
	get:
		if intro_list_screen == null:
			intro_list_screen = IntroListScreen.new()
			_main._add_screen(intro_list_screen)
			intro_list_screen.back_pressed.connect(_back_to_list)
			intro_list_screen.picked.connect(_open_intro)
		return intro_list_screen
var intro_deck_screen: IntroDeckScreen:
	get:
		if intro_deck_screen == null:
			intro_deck_screen = IntroDeckScreen.new()
			_main._add_screen(intro_deck_screen)
			intro_deck_screen.back_pressed.connect(
				func() -> void: _main._show_only(intro_list_screen, true)
			)
		return intro_deck_screen
## ショップをデッキ編集の導線から開いた。戻るとデッキ編集へ帰す。
var shopping := false

var _main: Control
## デッキ選択画面で確定するまで待たせている対局の導線(ランダム/CPU)。
var _pending := Callable()
## デッキ選択を終えた(または取りやめた)ときの戻り先。ルームマッチの専用画面は
## デッキを選び直した後もそこへ戻るため、ホーム固定にできない。
var _pick_return: Control


func _init(main: Control) -> void:
	_main = main


## ホームの「デッキ編集」。保存済みのデッキを並べた一覧から入る。
func open_list() -> void:
	list_screen.open_manage()
	_main._show_only(list_screen)


## 選ぶ途中で不足のあるデッキを直しに行った場合は、待たせていた導線を捨てる(GameDesign.md 21章)。
func edit(index: int) -> void:
	_forget_pick()
	editor_screen.open(index)
	_main._show_only(editor_screen)


## 対局を始める前に、保存済みデッキから使うものを選ばせる(GameDesign.md 9章)。
## **デッキを1つも保存していない場合は選択画面を挟まない**。その場合はプリセットの
## 「基本」で入る(GameDesign.md 18章)ため、選ぶ対象が存在しない。
func pick_then(start: Callable) -> void:
	if CardDeckSave.list_decks().is_empty():
		start.call()
		return
	_pending = start
	_pick_return = _main._hub
	list_screen.open_pick()
	_main._show_only(list_screen)


## `screen` で使うデッキを選び直す。選び終わったら `then` を呼び、選んでもやめても `screen` へ戻る。
func pick_for(screen: Control, then: Callable) -> void:
	_pending = then
	_pick_return = screen
	list_screen.open_pick(CardDeckListScreen.USE)
	_main._show_only(list_screen)


## デッキ編集から開いたショップなら、編集へ帰して true。
func return_from_shop() -> bool:
	if not shopping:
		return false
	shopping = false
	editor_screen.refresh_ownership()
	_main._show_only(editor_screen, true)
	return true


## 1つ選んだ。以後の初期値として覚えてから、待たせていた導線へ進む。
func _on_picked(index: int) -> void:
	CardDeckSave.set_selected_index(index)
	var start := _pending
	var back_to := _return_screen()
	_forget_pick()
	# 思考レベルのモーダルなどは戻り先の画面に重ねるため、先に戻してから始める。
	_main._show_only(back_to)
	if start.is_valid():
		start.call()


## 選ぶ途中で戻った場合は、待たせていた導線を捨てる。
func _leave_list() -> void:
	var back_to := _return_screen()
	_forget_pick()
	_main._show_only(back_to, true)


func _return_screen() -> Control:
	return _pick_return if _pick_return != null else _main.home_screen


func _forget_pick() -> void:
	_pending = Callable()
	_pick_return = null


func _create() -> void:
	editor_screen.open(-1)
	_main._show_only(editor_screen)


## 編集とみんなのデッキは一覧からしか開かないため、閉じたら一覧へ戻す。
func _back_to_list() -> void:
	list_screen.open_manage(true)
	_main._show_only(list_screen, true)


## デッキ編集でロックされたカードを押した先(GameDesign.md 21章)。
func _open_shop(set_id: String) -> void:
	shopping = true
	_main.shop_screen.open(set_id)
	_main._show_only(_main.shop_screen)


func _open_intros() -> void:
	intro_list_screen.open()
	_main._show_only(intro_list_screen)


func _open_intro(intro: Dictionary) -> void:
	intro_deck_screen.open(intro)
	_main._show_only(intro_deck_screen)
