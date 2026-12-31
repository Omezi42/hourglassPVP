extends RefCounted
## タイトルの裏で先に組む下ごしらえ(`Backstage`・`Main._lay_ahead()`、Architecture.md 4.0.6節)が、
## 見えるものと、後で本当に開いたときの動きを変えないことを確かめる。

const SENT_DECK := "とどいたデッキ"

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	await _test_draws_behind_the_title()
	_test_gate_starts_from_todays_progress()
	_test_list_keeps_the_news()


## 後から作った画面はタイトルより手前に並ぶ。描いているあいだだけ奥にいて、済んだら元の並びへ戻る。
func _test_draws_behind_the_title() -> void:
	var stage := Control.new()
	var backstage := Backstage.new()
	var title := Control.new()
	var screen := Control.new()
	var banner := Control.new()
	screen.visible = false
	for part: Node in [backstage, title, screen, banner]:
		stage.add_child(part)
	var tree := Engine.get_main_loop() as SceneTree
	tree.root.add_child(stage)
	var before := stage.get_children()
	var seen: Array[bool] = []
	var watch := func() -> void:
		if screen.visible:
			seen.append(screen.get_index() < title.get_index())
	tree.process_frame.connect(watch)
	await backstage.draw(screen, func(_screen: Control) -> bool: return false)
	tree.process_frame.disconnect(watch)
	_assert.call(not seen.is_empty() and not seen.has(false), "Backstage: draws behind the title")
	_assert.call(stage.get_children() == before, "Backstage: puts the order back")
	_assert.call(not screen.visible, "Backstage: hides the screen again")
	var draws := [0]
	screen.draw.connect(func() -> void: draws[0] += 1)
	var asked := [0]
	var once := func() -> bool:
		asked[0] += 1
		return asked[0] == 1
	await backstage.draw(screen, func(_screen: Control) -> bool: return false, once)
	_assert.call(asked[0] == 2 and draws[0] <= 1, "Backstage: stops drawing once told to")
	_assert.call(not screen.visible, "Backstage: hides the screen after stopping")
	stage.free()


## 裏で組んだ後に進み具合が変わっても(別の端末の記録が届くなど)、初めて開いたときに「越えた」演出を出さない。
func _test_gate_starts_from_todays_progress() -> void:
	SoloProgress.reset_for_test()
	var screen := GateScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.open()
	_win_a_gate(screen)
	screen.open()
	screen.opened()
	_assert.call(screen._field._stands[0].lit == 1, "GateScreen: shows the gate already crossed")
	_assert.call(screen._field._show == null, "GateScreen: the first look does not celebrate")
	_win_a_gate(screen)
	screen.open()
	screen.opened()
	_assert.call(screen._field._show != null, "GateScreen: coming back from a win celebrates")
	screen.free()
	SoloProgress.reset_for_test()


func _win_a_gate(screen: GateScreen) -> void:
	SoloProgress.record_win(StageReward.current_uid(), screen._challenge(), 7, 12)


## 届いたデッキの知らせは1度しか出ない。見えない画面が使い切らない。
func _test_list_keeps_the_news() -> void:
	DeckInboxService.reset_for_test()
	DeckInboxService._unannounced.append(SENT_DECK)
	var screen := CardDeckListScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	screen.lay_out()
	_assert.call(screen._news.is_empty(), "CardDeckListScreen: laying out shows no news")
	_assert.call(
		DeckInboxService.take_announcement().contains(SENT_DECK),
		"CardDeckListScreen: the news waits for the real opening"
	)
	screen.free()
	DeckInboxService.reset_for_test()
