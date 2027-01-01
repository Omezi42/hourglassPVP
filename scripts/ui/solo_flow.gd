class_name SoloFlow
extends RefCounted
## ソロモードの画面の行き来(GameDesign.md 27章、Architecture.md 10.15節)。`Main` の行数の上限のための切り出し。
## 選ぶ画面 → 関門 / 今週の主 → 対局 → 元の画面、とデッキ選択の往復を持つ。

var gate_screen: GateScreen:
	get:
		if gate_screen == null:
			gate_screen = _made(GateScreen.new())
			gate_screen.welcome.closed.connect(_main.home_screen.refresh_account)
		return gate_screen
var weekly_screen: WeeklyBossScreen:
	get:
		if weekly_screen == null:
			weekly_screen = _made(WeeklyBossScreen.new())
		return weekly_screen

var _main: Control


func _init(main: Control) -> void:
	_main = main


func _made(screen: ChallengeScreen) -> ChallengeScreen:
	_main._add_screen(screen)
	screen.back_pressed.connect(_main._show_hub_back)
	screen.battle_requested.connect(_battle.bind(screen))
	screen.deck_change_requested.connect(_pick_deck.bind(screen))
	return screen


## `screen` を開く。
func show(screen: ChallengeScreen, going_back := false) -> void:
	screen.open()
	_main._show_only(screen, going_back)


func _battle(challenge: SoloChallenge, screen: ChallengeScreen) -> void:
	_main.deck_flow.ready_then(_start.bind(challenge, screen), screen)


## デッキを選び直していても、選んであった相手と強さのまま始める。
func _start(challenge: SoloChallenge, screen: ChallengeScreen) -> void:
	challenge.deck = CardDeckSave.selected_deck()
	var stage: Control = _main._match_screen()
	stage.solo.start(challenge)
	_main.match_flow.enter(screen)


## 対局から戻る先が関門か今週の主なら、開き直して true。「デッキを替える」で閉じたときは続けてデッキ選択を開く。
func return_from_match(screen: Control) -> bool:
	if not screen is ChallengeScreen:
		return false
	if _main.card_match_screen.solo.wants_deck_change:
		screen.open()
		_pick_deck(screen as ChallengeScreen)
	else:
		show(screen as ChallengeScreen, true)
		if screen is GateScreen:
			(screen as GateScreen).offer_welcome_days()
	return true


func _pick_deck(screen: ChallengeScreen) -> void:
	_main.deck_flow.pick_for(screen, screen.open)
