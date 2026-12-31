extends SceneTree
## 遊び方と画面の見かたの合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。
## あわせて、板・砂の字・横に引く操作・ホイールでページが替わること、最後の板が閉じること、見本が最後まで動くことを見る。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const SETTLE_SECONDS := 0.4
const SWIPE := 160.0
## 引いた動きやページの滑り込みが落ち着くのを待つ上限。
const REST_LIMIT_MSEC := 3000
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


func _measure(name: String, screen: LearnPager) -> void:
	await create_timer(SETTLE_SECONDS).timeout
	# 次のページを先に組んで描いている間は、その見えない文も測ってしまう。
	while screen._beside_text.visible or not screen._ahead.is_stopped():
		await process_frame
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
	await _swipe(screen, -SWIPE)
	_expect(screen.page == 2, "%s: 左へ払っても次へ進まない" % title)
	await _swipe(screen, SWIPE)
	_expect(screen.page == 1, "%s: 右へ払っても前へ戻らない" % title)
	await _wheel(screen, MOUSE_BUTTON_WHEEL_DOWN)
	_expect(screen.page == 2, "%s: ホイールを下へ回しても次へ進まない" % title)
	await _wheel(screen, MOUSE_BUTTON_WHEEL_UP)
	_expect(screen.page == 1, "%s: ホイールを上へ回しても前へ戻らない" % title)
	await _pull_back(title, screen)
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
	_check_glass(stages, LessonStage.Act.WIN, 0, [1, 9])
	var foe_hp := stages[LessonStage.Act.WIN]._foe_hp
	_expect(foe_hp.left == 0 and foe_hp._shown == 0, "相手のHPが0で終わらない")
	_expect(foe_hp._won == 1.0, "相手のHPが0になっても、勝ちを告げない")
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
	var view := stages[act]._glasses[at]
	var found := [] if view.unit == null else [view.unit.health, view.unit.attack]
	var name: String = LessonStage.Act.keys()[act]
	_expect(found == goal, "見本 %s の%d体目が %s ではなく %s で終わる" % [name, at + 1, goal, found])
	var seen := [] if view.shown == null else [view.stats.health, view.stats.attack]
	_expect(seen == goal, "見本 %s の%d体目に出ている数字が %s ではなく %s" % [name, at + 1, goal, seen])


## 送られる所まで引くと板と章の字が先に替わり、手前へ戻して離すと、元のページの姿へ戻る。
func _pull_back(title: String, screen: LearnPager) -> void:
	var from := screen.size.x * 0.5
	var far := screen._plan.stride * 0.6
	screen._gui_input(_button(from, MOUSE_BUTTON_LEFT, true))
	screen._gui_input(_motion(from - far, -far))
	await create_timer(SETTLE_SECONDS).timeout
	_expect(screen._written == 2, "%s: 送られる所まで引いても、板が先に替わらない" % title)
	_expect(screen.page == 1, "%s: 離す前にページが替わる" % title)
	screen._gui_input(_motion(from, far))
	await create_timer(SETTLE_SECONDS).timeout
	screen._gui_input(_button(from, MOUSE_BUTTON_LEFT, false))
	await _rest(screen)
	_expect(screen.page == 1 and screen._written == 1, "%s: 戻して離しても、元のページへ戻らない" % title)
	_expect(screen._text.position == Vector2.ZERO, "%s: 戻った文がずれて残る" % title)
	_expect(not screen._beside_text.visible, "%s: 隣のページの文が残る" % title)
	if screen is RuleScreen:
		var glass: CardView = screen._stage._glasses[0]
		_expect(glass.art_layer.rise == 1.0, "%s: 戻った器が沈んだまま" % title)
		_expect(not screen._beside_stage.visible, "%s: 隣のページの見本が残る" % title)


func _rest(screen: LearnPager) -> void:
	var limit := Time.get_ticks_msec() + REST_LIMIT_MSEC
	await process_frame
	while (screen._pull.is_moving() or screen._is_sliding()) and Time.get_ticks_msec() < limit:
		await process_frame
	await process_frame


func _wheel(screen: LearnPager, way: MouseButton) -> void:
	screen._gui_input(_button(screen.size.x * 0.5, way, true))
	await _rest(screen)


func _button(x: float, index: MouseButton, pressed: bool) -> InputEventMouseButton:
	var event := InputEventMouseButton.new()
	event.button_index = index
	event.pressed = pressed
	event.position = Vector2(x, 0.0)
	return event


func _motion(x: float, by: float) -> InputEventMouseMotion:
	var event := InputEventMouseMotion.new()
	event.position = Vector2(x, 0.0)
	event.relative = Vector2(by, 0.0)
	event.button_mask = MOUSE_BUTTON_MASK_LEFT
	return event


func _swipe(screen: LearnPager, by: float) -> void:
	var from := screen.size.x * 0.5
	screen._gui_input(_button(from, MOUSE_BUTTON_LEFT, true))
	screen._gui_input(_motion(from + by, by))
	screen._gui_input(_button(from + by, MOUSE_BUTTON_LEFT, false))
	await _rest(screen)
