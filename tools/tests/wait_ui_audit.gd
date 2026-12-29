extends SceneTree
## ランクマッチの待機画面・待機の板・対局の前の場面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、待つのをやめる・相手が決まる・相手のデッキを待つあいだに向きが変わる流れを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

## 起きたことを待つ上限。混むとゲームの時間は実時間より遅く進むため、長めに取る。
const LIMIT_MSEC := 30000
const NEARLY := 0.99
## 「対戦相手を待っています」が出る(`CardMatchOpening.WAIT_SECONDS`)前に相手のデッキが届く秒と、文が出終わるはずの秒。
const EARLY_ARRIVAL := 0.3
const EARLY_SETTLE_SECONDS := 1.5
const DECK_NAME := "いちばん長いデッキの名前です、ね"
const WAITED_MSEC := 754000
## 相手の器が立ってから盤面になるまでに、1度ずつこの順に鳴る音。
const MEET_SOUNDS: Array[SoundBank.Sfx] = [
	SoundBank.Sfx.STAND, SoundBank.Sfx.FACE_OFF, SoundBank.Sfx.BOARD_OPEN
]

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
	AccountService._profile = {"display_name": "いちばん長い名前の人", "rank_tier": "gold3", "rank_stars": 2}
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_turn_to(portrait)
		await _audit_waiting()
		await _audit_banner()
		await _audit_opening()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("wait ui audit passed")
	else:
		print("wait ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _turn_to(portrait: bool) -> void:
	_portrait = portrait
	_side = "portrait" if portrait else "landscape"
	ScreenOrientation.force_portrait_for_test(portrait)
	_stage.size = ScreenOrientation.base_size()


## `ready` が起きるのを待ってから測る。測るあいだは画面を止める(経過時間の字がその間に書き変わると、
## 前の秒の字も拾って「重なる」になる)。
func _measure(name: String, screen: Control, ready: Callable) -> void:
	await process_frame
	await _until(ready, "%s: 測れる状態にならない" % name)
	screen.process_mode = Node.PROCESS_MODE_DISABLED
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)
	screen.process_mode = Node.PROCESS_MODE_INHERIT


## 秒数ではなく起きたことを待つ(`press_smoke.gd` と同じ)。秒数だと、混んでいる PC では演出の途中を測る。
func _until(done: Callable, problem: String) -> void:
	var limit := Time.get_ticks_msec() + LIMIT_MSEC
	while not done.call() and Time.get_ticks_msec() < limit:
		await process_frame
	_expect(done.call(), problem)


## 全画面でひと続きの地形が、動き終えて描き終わった。
static func _land_still() -> bool:
	var land := SandLand.scene()
	return land.is_inside_tree() and land.painted() and not land.traveling()


## 対局の前の場面の砂を描き終え、動きがすべて終わった。
static func _opening_still(opening: CardMatchOpening) -> bool:
	var ended := func(tween: Tween) -> bool: return not tween.is_valid() or not tween.is_running()
	return opening._painted and opening._tweens.all(ended)


## 両者の器が立ち、名前が出きった(このあと少し置いて沈む)。
static func _both_stand(opening: CardMatchOpening) -> bool:
	if opening._texts.size() < 2:
		return false
	var shown := func(text: Control) -> bool: return text.modulate.a > NEARLY
	var ground: float = opening._plan.spot.ground + MeetingSpot.BURY
	return opening._texts.all(shown) and is_equal_approx(opening._figures[1].position.y, ground)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _audit_waiting() -> void:
	var screen := CardRankedMatchScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	var left := [0]
	screen.back_pressed.connect(func() -> void: left[0] += 1)
	_wait_on(screen)
	await _measure("待機中", screen, _land_still)
	_expect(screen._stop_word.visible == _portrait, "縦と横で「待つのをやめる」の置き場所が違わない")
	screen._version_note = CardRankedMatchScreen.NEWER_VERSION
	screen._cpu.disabled = true
	screen._refresh()
	await _measure("版違い", screen, _land_still)
	(screen._stop_word if _portrait else screen._stop_slab).pressed.emit()
	_expect(left[0] == 1 and screen._step == CardRankedMatchScreen.Step.IDLE, "待つのをやめても戻らない")
	screen._fail(CardRankedMatchScreen.UNSYNCED, CardRankedMatchScreen.FAILED_HINT)
	await _measure("失敗", screen, _land_still)
	_expect(screen._planks.visible and screen._again.visible, "失敗したのに、やり直す板が無い")
	var others := screen._cpu.visible or screen._stop_slab.visible or screen._stop_word.visible
	_expect(not others and screen._back.visible, "失敗したのに、待機中の板が残る")
	_wait_on(screen)
	screen._step = CardRankedMatchScreen.Step.FOUND
	screen._show_found(false)
	var spot := MeetingSpot.of(_portrait)
	var arrived := func() -> bool:
		if screen._tween.is_running() or not screen._vessel.position.is_equal_approx(spot.foot()):
			return false
		return _land_still()
	await _measure("見つかった", screen, arrived)
	screen._on_back_pressed()
	_expect(left[0] == 1, "相手が決まったあとに戻れてしまう")
	_expect(SandLand.here() == MeetingSpot.POSE, "地形が対局の前の場面の姿にならない")
	_expect(
		screen._vessel.position.is_equal_approx(MeetingSpot.of(_portrait).foot()), "器が立つ場所へ着かない"
	)
	screen.reset_after_match()
	_expect(screen._vessel.position.is_equal_approx(screen._plan.foot), "対局のあと器が元へ戻らない")
	screen.queue_free()
	await process_frame


static func _wait_on(screen: CardRankedMatchScreen) -> void:
	screen._step = CardRankedMatchScreen.Step.WAITING
	screen.started_msec = Time.get_ticks_msec() - WAITED_MSEC
	screen._deck_name = DECK_NAME
	screen._standing = RankStanding.current()
	screen._others = 12
	screen._lay_out()
	screen._refresh()
	screen._browse.disabled = false
	screen._cpu.disabled = false
	screen._on_announce_result(true)


func _audit_banner() -> void:
	var host := Control.new()
	host.size = _stage.size
	_stage.add_child(host)
	var banner := RankedWaitBanner.new()
	host.add_child(banner)
	banner.apply_orientation(_portrait)
	banner.begin(Time.get_ticks_msec() - WAITED_MSEC)
	banner.set_shown(true)
	await _measure("待機の板", host, _land_still)
	banner.flash("ランクマッチの待機をやめてから遊べます")
	_expect(not banner._open.visible, "知らせに入口が重なる")
	await _measure("待機の板の知らせ", host, _land_still)
	banner.show_ended("%s。%s" % [CardRankedMatchScreen.UNSYNCED, CardRankedMatchScreen.FAILED_HINT])
	await _measure("待機の板の失敗", host, _land_still)
	host.queue_free()
	await process_frame


func _audit_opening() -> void:
	SandLand.settle(MeetingSpot.POSE)
	var board := CardMatchScreen.new()
	_stage.add_child(board)
	board.visible = true
	board.apply_orientation(_portrait)
	board._reset_for_new_match()
	board._match_kind = CurrencyRules.MatchKind.RANKED
	board._own_bar.display_name = "いちばん長い名前の人"
	var opening := board._opening
	CardMatchOpening.wait(board)
	var still := _opening_still.bind(opening)
	await _measure("相手のデッキを待つ", opening, still)
	_expect(opening.waiting() and opening._patience.modulate.a > 0.9, "待っていると言わない")
	_expect(not opening._cover.visible, "砂を描き終えても幕が残る")
	_turn_to(not _portrait)
	board.apply_orientation(_portrait)
	await _measure("待つあいだに向きが変わる", opening, still)
	_expect(opening.waiting() and opening.size == Vector2(_stage.size), "向きが変わると待ちが続かない")
	_turn_to(not _portrait)
	board.apply_orientation(_portrait)
	opening.say("対戦相手の応答がありません。通信状態を確認してください")
	await _measure("相手が来ない", opening, still)
	_expect(not opening._headline.visible, "相手が来ないのに「見つかりました」が残る")
	var done := [false]
	SoundBank.play_log.clear()
	opening.play(CardMatchOpening._own_of(board), _foe(), func() -> void: done[0] = true)
	await _measure("両者が立つ", opening, _both_stand.bind(opening))
	await _until(func() -> bool: return done[0] and not opening.visible, "対局の盤面へ進まない")
	var heard := SoundBank.play_log.filter(func(sfx: int) -> bool: return sfx in MEET_SOUNDS)
	_expect(SoundBank.is_muted() or heard == MEET_SOUNDS, "相手の器が立つ音から盤面になる音までが、順番に鳴らない")
	await _check_early_foe(board)
	board.queue_free()
	await process_frame


## 待っていると言う前に相手が届いたら、待ちの文と「戻る」を後から出さない。
func _check_early_foe(board: CardMatchScreen) -> void:
	var opening := board._opening
	CardMatchOpening.wait(board)
	while not opening._painted:
		await process_frame
	await create_timer(EARLY_ARRIVAL).timeout
	opening.play(CardMatchOpening._own_of(board), _foe(), Callable())
	await create_timer(EARLY_SETTLE_SECONDS).timeout
	_expect(opening.visible and opening._texts.size() == 2, "相手の名前が出ていない")
	_expect(opening._patience.modulate.a == 0.0, "早く届いた相手の名前に、待ちの文が重なる")
	opening.stop()


static func _foe() -> MeetingPlate.Player:
	var foe := MeetingPlate.Player.new()
	foe.name = "いちばん長い名前の人"
	foe.title = "駆け出し決闘者"
	foe.standing = "ゴールド1"
	return foe
