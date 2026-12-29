extends SceneTree
## ルームマッチの画面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、入口で押せるもの・部屋へ入る・相手が席に着く・開始する・出る・対局の前の場面へつながる流れを見る。
## 通信はしない(`RoomMatch` の知らせを直に送る)。引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.9
const LONG_DECK := "いちばん長いデッキの名前です、ね"
const LONG_NAME := "いちばん長い名前の人"
const CODE := "4821"

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _side := ""
var _portrait := false
var _expected := 0


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	AccountService._profile = {"display_name": LONG_NAME}
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_entrance()
		await _audit_host()
		await _audit_guest()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("room ui audit passed")
	else:
		print("room ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: CardRoomScreen) -> void:
	screen._entrance.deck_name = LONG_DECK
	screen._entrance.refresh()
	screen._lobby.own.deck = LONG_DECK
	screen._lobby.refresh()
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _open() -> CardRoomScreen:
	var screen := CardRoomScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	return screen


func _give_room(screen: CardRoomScreen) -> void:
	screen._room = RoomMatch.new(null, null)
	screen.add_child(screen._room)


func _close(screen: CardRoomScreen) -> void:
	screen.queue_free()
	await process_frame


func _audit_entrance() -> void:
	var screen := _open()
	var entrance := screen._entrance
	entrance.crowd = RankedWaitLine.room_entrance_line(12)
	await _measure("入口", screen)
	await _audit.check_turned("%s/払った砂" % _side, screen, entrance.sand, true)
	_expect(entrance._join.disabled and not entrance.create_slab.disabled, "コードが空なのに参加できる")
	entrance.tiles.type(CODE)
	_expect(not entrance._join.disabled, "4桁そろっても参加できない")
	screen._on_time_limit_picked(false)
	for reason: String in ["version_newer", "not_found"]:
		screen._step = CardRoomScreen.Step.JOINING
		screen._on_join_failed(reason)
		_expect(screen._step == CardRoomScreen.Step.ENTRANCE, "失敗しても入口へ戻らない")
		await _measure("参加の失敗 " + reason, screen)
	screen._step = CardRoomScreen.Step.CREATING
	screen._on_dots()
	await _measure("作成中", screen)
	_expect(entrance.create_slab.disabled and entrance._join.disabled, "通信のあいだに押せる")
	screen._fail(CardRoomScreen.OFFLINE)
	await _measure("作成の失敗", screen)
	await _close(screen)


func _audit_host() -> void:
	var screen := _open()
	var lobby := screen._lobby
	screen._step = CardRoomScreen.Step.CREATING
	_give_room(screen)
	screen._on_room_created(CODE)
	await _measure("相手を待つ", screen)
	_expect(lobby._start.disabled, "相手が居ないのに開始できる")
	_expect(not screen._entrance.visible and not screen._entrance.planks.visible, "入口が残る")
	lobby.foe = MeetingPlate.Player.new()
	lobby.foe.name = LONG_NAME
	lobby.foe.title = "駆け出し決闘者"
	SoundBank.play_log.clear()
	lobby.seat_foe(false)
	screen._refresh()
	# 器の重みで沈んだ板が止まってから測る(動いている間に描き直すと、同じ字を2か所に数える)。
	await lobby._drop.finished
	while lobby._start.is_processing():
		await process_frame
	await _measure("相手が着く", screen)
	_expect(
		SoundBank.is_muted() or SoundBank.play_log.count(SoundBank.Sfx.FOE_SEATED) == 1,
		"相手が席に着く音が1度だけ鳴らない"
	)
	_expect(not lobby._start.disabled, "相手が着いても開始できない")
	await _audit.check_turned("%s/部屋の中の払った砂" % _side, screen, lobby.sand, true)
	_expect(
		lobby.foe_vessel.position.is_equal_approx(lobby.foot(MeetingPlate.Seat.FOE)), "相手の器が席に着かない"
	)
	lobby.trouble = CardRoomScreen.NOT_STARTED
	await _measure("開始できない", screen)
	_turn(screen)
	await _measure("向きが変わる", screen)
	_expect(screen._step == CardRoomScreen.Step.SEATED and lobby.visible, "向きが変わると部屋を出る")
	_turn(screen)
	screen._gather()
	await create_timer(SETTLE_SECONDS).timeout
	var spot := MeetingSpot.of(_portrait)
	_expect(SandLand.here() == MeetingSpot.POSE, "地形が対局の前の場面の姿にならない")
	_expect(screen._vessel.position.is_equal_approx(spot.foot()), "自分の器が場所へ着かない")
	_expect(lobby.foe_vessel.position.is_equal_approx(spot.foot(1)), "相手の器が場所へ着かない")
	await _audit_opening()
	screen.reset_after_match()
	_expect(screen._entrance.visible and not lobby.visible, "対局のあと入口へ戻らない")
	await _close(screen)


func _turn(screen: CardRoomScreen) -> void:
	_portrait = not _portrait
	ScreenOrientation.force_portrait_for_test(_portrait)
	_stage.size = ScreenOrientation.base_size()
	screen.apply_orientation(_portrait)


## 部屋から続くときは、初めから2つの器が立ち、名前が届いたら出る。
func _audit_opening() -> void:
	var board := CardMatchScreen.new()
	_stage.add_child(board)
	board.visible = true
	board.apply_orientation(_portrait)
	board._reset_for_new_match()
	board._match_kind = CurrencyRules.MatchKind.ROOM
	board._own_bar.display_name = LONG_NAME
	var opening := board._opening
	CardMatchOpening.wait(board)
	var foot := MeetingSpot.of(_portrait).foot(1)
	_expect(opening._figures[1].position.is_equal_approx(foot), "相手の器が立っていない")
	_expect(not opening._headline.visible, "部屋から来たのに「見つかりました」と出る")
	board._foe_bar.display_name = LONG_NAME
	CardMatchOpening.greet(board)
	await create_timer(2.0).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, "対局の前"], opening, _portrait)
	_expect(opening._texts.size() == 2, "相手の名前が出ない")
	opening.play(
		CardMatchOpening._own_of(board), CardMatchOpening._player_of(board.foe_bar), Callable()
	)
	_expect(opening._texts.size() == 2, "相手の名前が二重になる")
	board.queue_free()
	await process_frame


func _audit_guest() -> void:
	var screen := _open()
	var left := [0]
	screen.back_pressed.connect(func() -> void: left[0] += 1)
	screen._entrance.tiles.type(CODE)
	screen._step = CardRoomScreen.Step.JOINING
	_give_room(screen)
	screen._enter_lobby(false, CODE)
	screen._lobby.foe = MeetingPlate.Player.new()
	screen._lobby.foe.name = LONG_NAME
	screen._lobby.seat_foe(true)
	screen._refresh()
	await _measure("開始を待つ", screen)
	_expect(not screen._lobby._start.visible, "参加した側に「対局を開始」が出る")
	screen._discard_room()
	screen._on_back_pressed()
	await _measure("部屋を出る", screen)
	_expect(screen._step == CardRoomScreen.Step.ENTRANCE and left[0] == 0, "部屋から入口へ戻らない")
	_expect(not screen._lobby.foe_vessel.visible, "部屋を出ても相手の器が残る")
	screen._on_back_pressed()
	_expect(left[0] == 1, "入口から前の画面へ戻らない")
	await _close(screen)
