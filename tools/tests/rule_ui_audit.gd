extends SceneTree
## 遊び方と画面の見かたの合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、板・砂の字・横に払う操作でページが替わること、最後の板が閉じること、見本が最後まで動くことを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.4
const SWIPE := 160.0
## いちばん長い見本(砂が落ちきって砕け、もう一度立つ)が終わるまで。
const LESSON_SECONDS := 7.8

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
	var args := OS.get_cmdline_user_args()
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_pager("遊び方", RuleScreen.new())
		await _audit_pager("画面の見かた", ScreenGuideScreen.new())
		for entry in ScreenGuideEntries.ENTRIES:
			var plain := SandText.title_font(entry["title"]) == TextGlyphs.ui_font()
			_expect(not plain, "%s: 見出しの明朝に無い字がある" % entry["title"])
		await _audit_lessons()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != _expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, _expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("rule ui audit passed")
	else:
		print("rule ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _measure(name: String, screen: Control) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	_expected += 1
	await _audit.check("%s/%s" % [_side, name], screen, _portrait)
	_audit.check_buried("%s/%s" % [_side, name], screen._pose_name)


func _expect(ok: bool, what: String) -> void:
	if not ok:
		_audit.problems.append("%s: %s" % [_side, what])


func _audit_pager(title: String, screen: LearnPager) -> void:
	_stage.add_child(screen)
	SoundBank.wire_tree(screen)
	screen.visible = true
	screen.settle()
	screen.open()
	var closed := [0]
	screen.back_pressed.connect(func() -> void: closed[0] += 1)
	for i in screen._count():
		_expect(screen.page == i, "%s: 「次へ」で%d番目へ進まない" % [title, i + 1])
		await _measure("%s %d" % [title, i + 1], screen)
		screen._next.pressed.emit()
	_expect(closed[0] == 1, "%s: 最後の板で閉じない" % title)
	for i in screen._items.size():
		screen._items[i].pressed.emit()
		_expect(screen._word_of(screen.page) == i, "%s: 砂の字の%d番目へ移らない" % [title, i + 1])
	screen.go_to(1)
	_swipe(screen, -SWIPE)
	_expect(screen.page == 2, "%s: 左へ払っても次へ進まない" % title)
	_swipe(screen, SWIPE)
	_expect(screen.page == 1, "%s: 右へ払っても前へ戻らない" % title)
	screen.open()
	_expect(screen.page == 0, "%s: 開き直しても先頭へ戻らない" % title)
	screen.queue_free()
	await process_frame


## 動く見本を同時に始め、本当の対局と同じ数字で終わるかを見る。
func _audit_lessons() -> void:
	var stages: Dictionary[LessonStage.Act, LessonStage] = {}
	for page in RulePages.pages():
		var stage := LessonStage.new()
		_stage.add_child(stage)
		var plan := LessonStage.portrait_plan() if _portrait else LessonStage.Plan.new()
		stage.arrange(plan, SandLand.ground_of("lesson"))
		stage.show_page(page, true)
		stages[page["act"]] = stage
	await create_timer(LESSON_SECONDS).timeout
	_check_glass(stages, LessonStage.Act.DROP, 0, [5, 0])
	_check_glass(stages, LessonStage.Act.FLIP, 0, [4, 1])
	_check_glass(stages, LessonStage.Act.FLIP_RIGHT, 0, [2, 3])
	_check_glass(stages, LessonStage.Act.FLIP_RIGHT, 1, [])
	_check_glass(stages, LessonStage.Act.STRIKE, 0, [1, 2])
	_check_glass(stages, LessonStage.Act.STRIKE, 1, [4, 2])
	_check_glass(stages, LessonStage.Act.COMPARE, 0, [2, 3])
	_check_glass(stages, LessonStage.Act.COMPARE, 1, [2, 1])
	_expect(stages[LessonStage.Act.PLAY]._glasses[0].visible, "札から器が立たない")
	var hand := stages[LessonStage.Act.REDRAW]._cards
	_expect(hand[1].card.id == "shield" and hand[3].card.id == "dash", "手札が引き直されない")
	for stage: LessonStage in stages.values():
		stage.queue_free()
	await process_frame


## `goal` は体力と攻撃力。空なら砕けている。
func _check_glass(
	stages: Dictionary[LessonStage.Act, LessonStage], act: LessonStage.Act, at: int, goal: Array
) -> void:
	var unit := stages[act]._glasses[at].unit
	var found := [] if unit == null else [unit.health, unit.attack]
	var name: String = LessonStage.Act.keys()[act]
	_expect(found == goal, "見本 %s の%d体目が %s ではなく %s で終わる" % [name, at + 1, goal, found])


func _swipe(screen: LearnPager, by: float) -> void:
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = screen.size * 0.5
	screen._gui_input(press)
	var move := InputEventMouseMotion.new()
	move.position = press.position + Vector2(by, 0.0)
	move.relative = Vector2(by, 0.0)
	move.button_mask = MOUSE_BUTTON_MASK_LEFT
	screen._gui_input(move)
	var lift := InputEventMouseButton.new()
	lift.button_index = MOUSE_BUTTON_LEFT
	lift.position = move.position
	screen._gui_input(lift)
