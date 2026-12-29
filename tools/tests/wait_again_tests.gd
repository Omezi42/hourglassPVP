extends RefCounted
## 失敗で終わった待機画面の「再度マッチング」(GameDesign.md 11章)。その場で、同じデッキのまま待機をやり直すこと。
##
## 書き込みはすべて失敗させる。キューへ入れてしまうと、募集の知らせ(`QueueNotifier`)が本物の Discord へ飛ぶため。

const FakeClient = preload("res://tools/tests/fake_firestore_client.gd")
const DECK_NAME := "砂嵐の前"
const ALWAYS := 1000
const LIMIT_FRAMES := 600
const SETTLE_FRAMES := 20

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	AccountService.reset()
	var kept := [NetSession.auth, NetSession.client, NetSession._signed_in]
	var auth := FirebaseAuth.new(null)
	auth.uid = "uid-wait-again"
	var client := FakeClient.new(auth)
	client.fail_commits = ALWAYS
	var root := (Engine.get_main_loop() as SceneTree).root
	root.add_child(auth)
	root.add_child(client)
	var fields := {"rank_season": RankProgress.current_season_key()}
	client.store[AccountService.path(auth.uid)] = {"fields": fields, "update_time": "start"}
	AccountService.apply_local_fields(fields)
	NetSession.auth = auth
	NetSession.client = client
	NetSession._signed_in = true

	var screen := CardRankedMatchScreen.new()
	root.add_child(screen)
	screen.visible = true
	await _wait_again(screen)
	await _late_answers(screen)

	screen.free()
	client.free()
	auth.free()
	NetSession.auth = kept[0]
	NetSession.client = kept[1]
	NetSession._signed_in = kept[2]
	AccountService.reset()


func _wait_again(screen: CardRankedMatchScreen) -> void:
	var told: Array[String] = []
	screen.waiting_ended.connect(func(message: String) -> void: told.append(message))
	var deck := CardPresetDecks.basic().map(func(card: CardData) -> String: return card.id)
	screen.deck = deck.duplicate()
	screen._deck_name = DECK_NAME
	screen._standing = RankStanding.current()
	screen._fail(CardRankedMatchScreen.FAILED, CardRankedMatchScreen.FAILED_HINT)
	for turn in 2:
		_check_ended(screen, "%d回目" % (turn + 1))
		screen._again.pressed.emit()
		_assert.call(screen._step == CardRankedMatchScreen.Step.WAITING, "押したらその場で待機に戻ること")
		_assert.call(screen._cpu.visible and not screen._again.visible, "待機の板へ戻ること")
		_assert.call(screen.deck == deck and screen._deck_name == DECK_NAME, "同じデッキで待つこと")
		var left := LIMIT_FRAMES
		while screen._step == CardRankedMatchScreen.Step.WAITING and left > 0:
			await screen.get_tree().process_frame
			left -= 1
	_check_ended(screen, "やり直しても失敗したあと")
	_assert.call(told.size() == 3, "失敗のたびに1度だけ知らせること")


## やめた後・やめてすぐ始め直した後に届いた、前の待機のサインインの返事では何も変えない。
func _late_answers(screen: CardRankedMatchScreen) -> void:
	var told: Array[String] = []
	screen.waiting_ended.connect(func(message: String) -> void: told.append(message))
	NetSession._signed_in = false
	NetSession._signing_in = true
	screen._again.pressed.emit()
	screen._on_back_pressed()
	NetSession._signing_in = false
	await _frames(screen)
	_assert.call(screen._step == CardRankedMatchScreen.Step.IDLE, "やめた待機が、後から失敗に変わらないこと")
	_assert.call(told.is_empty(), "やめた待機の失敗を知らせないこと: %s" % [told])

	NetSession._signing_in = true
	screen._enter_queue()
	screen._on_back_pressed()
	screen._enter_queue()
	NetSession._signed_in = true
	NetSession._signing_in = false
	await _frames(screen)
	_assert.call(told.size() == 1, "始め直した待機だけがキューへ入ること: %s" % [told])


static func _frames(screen: Node) -> void:
	for i in SETTLE_FRAMES:
		await screen.get_tree().process_frame


func _check_ended(screen: CardRankedMatchScreen, when: String) -> void:
	_assert.call(screen._step == CardRankedMatchScreen.Step.ENDED, "%s: 失敗で終わっていること" % when)
	_assert.call(screen._planks.visible and screen._again.visible, "%s: やり直す板があること" % when)
	var others := screen._cpu.visible or screen._stop_slab.visible or screen._stop_word.visible
	_assert.call(not others, "%s: 板は1つだけにすること" % when)
	_assert.call(screen._ground.visible, "%s: 使用デッキの名前を残すこと" % when)
