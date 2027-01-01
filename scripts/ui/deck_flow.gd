class_name DeckFlow
extends RefCounted
## デッキの画面の行き来(Architecture.md 4.5節)。`Main` の行数の上限のための切り出し。
## 一覧 → 編集 / みんなのデッキ → 1件と、使うデッキを選ぶ往復を持つ。

## デッキ一覧。管理と、使うデッキ選びの両方をこの1画面が兼ねる。
var list_screen: CardDeckListScreen:
	get:
		if list_screen == null:
			list_screen = CardDeckListScreen.new()
			_main._add_screen(list_screen)
			list_screen.back_pressed.connect(_leave_list)
			list_screen.create_requested.connect(_create)
			list_screen.edit_requested.connect(edit)
			list_screen.deck_picked.connect(_on_picked)
			list_screen.fight_requested.connect(_fight_with)
			list_screen.intros_requested.connect(_open_intros)
		return list_screen
var editor_screen: CardDeckEditorScreen:
	get:
		if editor_screen == null:
			editor_screen = CardDeckEditorScreen.new()
			_main._add_screen(editor_screen)
			editor_screen.back_pressed.connect(_back_to_list)
			editor_screen.shop_requested.connect(
				func(set_id: String) -> void: _main.open_shop(editor_screen, set_id)
			)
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

var _main: Control
## デッキを選び終えたら進む先。
var _pending := Callable()
## デッキ選択を終えた(または取りやめた)ときに帰す、開いた元の画面。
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


## 選んでいるデッキで `screen` から対局へ進む。持っていないカードが入っていて使えないときだけ、
## 先にデッキ選択を開く(GameDesign.md 9章・21章)。自分のデッキで始める入口は、必ずここを通す。
func ready_then(
	start: Callable, screen: Control = _main._hub, use_label := CardDeckListScreen.FIGHT
) -> void:
	if CardDeckSave.within_limit(CardDeckSave.selected_deck()):
		start.call()
	else:
		pick_for(screen, start, use_label)


## `screen` で使うデッキを選び直す。選んでもやめても `screen` へ戻り、選んだら続けて `then` を呼ぶ。
func pick_for(screen: Control, then := Callable(), use_label := CardDeckListScreen.USE) -> void:
	_pending = then
	# 一覧を見ている間に始まった対局(GameDesign.md 11章)からは、その前にいた入口へ帰す。
	_pick_return = _main._hub if screen == list_screen else screen
	list_screen.open_pick(use_label)
	_main._show_only(list_screen)


## 管理の一覧の「対局する」。そのデッキを使うデッキにして、対局の種類を選ぶ画面へ。
## 途中の対局が残っていれば、「対局へ戻る」のあるホームへ(新しい対局で上書きしないように)。
func _fight_with(index: int) -> void:
	CardDeckSave.set_selected_index(index)
	if not OnlineResume.pending().is_empty():
		_main.show_again(_main.home_screen)
		return
	_main._show_choice(_main.battle_choice)


## 1つ選んだ。以後の初期値として覚えてから、待たせていた導線へ進む。
func _on_picked(index: int) -> void:
	CardDeckSave.set_selected_index(index)
	var start := _pending
	var back_to := _return_screen()
	_forget_pick()
	# 思考レベルのモーダルなどは戻り先の画面に重ねるため、先に戻してから始める。
	_main.show_again(back_to, false)
	if start.is_valid():
		start.call()


## 選ぶ途中で戻った場合は、待たせていた導線を捨てる。
func _leave_list() -> void:
	var back_to := _return_screen()
	_forget_pick()
	_main.show_again(back_to)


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


func _open_intros() -> void:
	intro_list_screen.open()
	_main._show_only(intro_list_screen)


func _open_intro(intro: Dictionary) -> void:
	intro_deck_screen.open(intro)
	_main._show_only(intro_deck_screen)
