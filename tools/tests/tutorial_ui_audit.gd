extends SceneTree
## 誘導対局の画面の合格基準(機械で測れるもの。`SandAudit`)を縦横で確かめる。台本を最後まで指しながら、
## すなえるの言葉が替わるたびに、字の大きさ・重なり・見切れと、相手の駒や「つぎへ」に掛からないかを見る。
## 途中で1度、反対の向きへ替えて戻す。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。`large` で文字の大きさを「大」にする。

const POLL_SECONDS := 0.05
const MAX_POLLS := 1200
const SPEED := 6.0
## 向きを替えて戻す手順の番号。
const TURN_AT := 6

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport
var _screen: CardMatchScreen
var _side := ""
var _portrait := false


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	var args := OS.get_cmdline_user_args()
	if args.has("large"):
		TextSize.set_for_test(true)
	Engine.time_scale = SPEED
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		_portrait = portrait
		_side = "portrait" if portrait else "landscape"
		await _play()
	Engine.time_scale = 1.0
	ScreenOrientation.force_portrait_for_test(false)
	CardMatchLayout.choose(false)
	_audit.finish()
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("tutorial ui audit passed")
	else:
		print("tutorial ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _face(portrait: bool) -> void:
	ScreenOrientation.force_portrait_for_test(portrait)
	CardMatchLayout.choose(portrait)
	_stage.size = ScreenOrientation.base_size()


func _play() -> void:
	_face(_portrait)
	_screen = CardMatchScreen.new()
	_stage.add_child(_screen)
	_screen.apply_orientation(_portrait)
	SoundBank.wire_tree(_screen)
	await create_timer(POLL_SECONDS).timeout
	_screen.start_tutorial_match()
	var t: CardMatchTutorial = _screen._tutorial
	var heard := ""
	var turned := false
	for i in MAX_POLLS:
		await create_timer(POLL_SECONDS).timeout
		if t.visible and _has_spoken(t) and t._voice.text != heard:
			heard = t._voice.text
			await _measure(t)
			if t._voice.place() == TutorialVoice.Place.RESULT:
				_screen.queue_free()
				return
		if t._index == TURN_AT and not turned:
			turned = true
			for portrait: bool in [not _portrait, _portrait]:
				_face(portrait)
				_screen.apply_orientation(portrait)
				await create_timer(POLL_SECONDS).timeout
		_advance(t)
	_audit.problems.append("%s: 結果の一言まで届かない(手順 %d)" % [_side, t._index])


func _has_spoken(t: CardMatchTutorial) -> bool:
	return not t._due and t._voice._shown >= t._voice._length()


func _measure(t: CardMatchTutorial) -> void:
	var tag := "%s/%02d" % [_side, t._index]
	await _audit.check(tag, t, _portrait)
	var walls: Array[Rect2] = []
	if t._voice.place() == TutorialVoice.Place.BOARD:
		for view: CardView in _screen._foe_slots:
			if not view.is_empty():
				walls.append(view.get_global_rect())
	for wall in walls:
		for text: Dictionary in _audit.texts():
			if wall.intersects(text["rect"]):
				_audit.problems.append("%s: 「%s」が相手の駒に掛かる" % [tag, text["name"]])


## 台本の手を1つ進める。
func _advance(t: CardMatchTutorial) -> void:
	var state := _screen.state
	if state.is_match_over() or not _has_spoken(t):
		return
	if t._showing_done or not t._callout_active.is_empty():
		t._on_next_pressed()
	elif state.mulligan_pending:
		_screen._mulligan._on_confirm_pressed()
	elif state.current_turn == _screen.my_side and not _screen.strike_busy():
		var step := t._current_step()
		if str(step.get("side", "")) != "a" or t._is_auto(step):
			return
		var moves := TutorialMoves.new(state, _screen.my_side, t._refs)
		var action := moves.cpu_action(_screen.my_side, step)
		if not action.is_empty():
			_screen._perform(action)
