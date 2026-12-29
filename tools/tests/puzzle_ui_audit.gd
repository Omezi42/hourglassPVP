extends SceneTree
## リーサルパズルの画面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、触れた問題が空で読めること・押すと選ばれること・解いて戻ると次の問題へ移ることを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.35
const DRAIN_SECONDS := 2.0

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
	PuzzleProgress.reset_for_test()
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_screen()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("puzzle ui audit passed")
	else:
		print("puzzle ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _audit_screen() -> void:
	var stages := PuzzleLibrary.all_stages()
	var screen := CardPuzzlePickerScreen.new()
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	var rack := screen._rack
	_expect(screen._stage == stages[0], "はじめは1問目を選んでいない")
	for i in stages.size():
		_touch(rack, i, true)
		_expect(screen._stage == stages[i], "%d番目の砂時計を押しても選ばれない" % (i + 1))
		await _measure(stages[i].title, screen)
	_touch(rack, 0, true)
	_touch(rack, 3, false)
	_expect(screen._brief._stage == stages[3], "触れた問題が空に出ない")
	rack.mouse_exited.emit()
	_expect(screen._brief._stage == stages[0], "離れても、選んでいる問題へ戻らない")
	await _audit_solving(screen, stages)
	screen._index.open(screen._solved(), screen._stage)
	await _measure("一覧", screen._index)
	screen._index.picked.emit(stages[7])
	screen._index.close()
	_expect(screen._stage == stages[7], "一覧から選べない")
	screen._daily = null
	screen._compose()
	await _measure("今日の1問が無い日", screen)
	await _audit.check_turned("%s/払った砂" % _side, screen, screen._go.sand, true)
	screen.queue_free()
	await process_frame


## 1問目を解いて戻る。
func _audit_solving(screen: CardPuzzlePickerScreen, stages: Array[PuzzleStageData]) -> void:
	PuzzleProgress.mark_cleared("", stages[0].id)
	screen.open()
	_expect(not screen._rack._glasses[0].solved, "解く前の姿で出ていない")
	screen.opened()
	await create_timer(DRAIN_SECONDS).timeout
	_expect(screen._rack._glasses[0].solved, "解いた問題の砂が落ちきらない")
	_expect(screen._stage == stages[1], "次のまだの問題へ移らない")
	_touch(screen._rack, 0, true)
	_expect(screen._go.label == CardPuzzlePickerScreen.AGAIN, "解いた問題の板が替わらない")
	await _measure("解いた問題", screen)
	PuzzleProgress.reset_for_test()


## i番目の砂時計の真ん中に触れる(`press` なら押す)。
func _touch(rack: PuzzleRack, i: int, press: bool) -> void:
	var at := rack.foot_of(i) - rack.position - Vector2(0.0, rack._plan.tall * 0.5)
	var motion := InputEventMouseMotion.new()
	motion.position = at
	rack._gui_input(motion)
	if press:
		var click := InputEventMouseButton.new()
		click.position = at
		click.pressed = true
		click.button_index = MOUSE_BUTTON_LEFT
		rack._gui_input(click)
