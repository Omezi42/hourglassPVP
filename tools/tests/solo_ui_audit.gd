extends SceneTree
## 関門と今週の主の画面の合格基準(機械で測れるもの。`SandAudit`)を、進み具合ごとに縦横で確かめる。
## あわせて、15の相手がどれも指で選べること、板の文が手前の砂に隠れないこと、向きを変えても板が砂の層から
## 外れないことを見る。
## `scripts/ui/` を読むため `run_tests.gd` とは別に `tools/check.sh` から起動する。
## 引数 `-- landscape` / `-- portrait` で向きを絞る(省略で両方)。

const CROSSED: Array[int] = [0, 5, 11]
const WEEKS: Array[String] = ["2026-12-07", "2026-12-14", "2026-12-21"]
const STANDINGS: Array[String] = ["empty", "ranked", "outside", "signed_out"]
const UID := "audit"
const ROWS := 12
## 1つの器に割り当てる幅の下限(横 / 縦)。
const MIN_SPAN := Vector2(40.0, 72.0)

## `SandAudit` より先に部品を読む(`SandAudit` から読み始めると、終了のときに Godot が落ちる)。
var _parts := SandWord
var _audit: SandAudit
var _stage: SubViewport


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	_audit = SandAudit.new()
	_stage = SubViewport.new()
	root.add_child(_stage)
	var args := OS.get_cmdline_user_args()
	var expected := 0
	for portrait: bool in [false, true]:
		if args.has("portrait" if not portrait else "landscape"):
			continue
		ScreenOrientation.force_portrait_for_test(portrait)
		_stage.size = ScreenOrientation.base_size()
		await _audit_gates(portrait)
		await _audit_weekly(portrait)
		await _audit_turned(portrait)
		var stands := SoloGateLibrary.all_gates().size() + SoloGateLibrary.all_bosses().size()
		expected += CROSSED.size() * stands + WEEKS.size() * STANDINGS.size()
	ScreenOrientation.force_portrait_for_test(false)
	_audit.finish()
	if _audit.checked != expected:
		_audit.problems.append("測った画面が %d/%d しかない" % [_audit.checked, expected])
	for line in _audit.problems:
		print(line)
	if _audit.problems.is_empty():
		print("solo ui audit passed")
	else:
		print("solo ui audit FAILED: %d" % _audit.problems.size())
	quit()


func _open(screen: ChallengeScreen) -> void:
	screen.visible = true
	_stage.add_child(screen)
	# `Main` は起動時に一度だけ全ボタンへ音をつなぐ。後から作る部品は自分でつなぐ必要がある。
	SoundBank.wire_tree(screen)
	screen.settle()
	screen.open()
	screen.opened()


func _close(screen: ChallengeScreen) -> void:
	screen.queue_free()
	await process_frame


func _audit_gates(portrait: bool) -> void:
	var everyone := SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses()
	for crossed in CROSSED:
		SoloProgress.reset_for_test()
		var record: Dictionary = SoloProgress._entry(StageReward.current_uid())[SoloProgress.GATES]
		for gate in SoloGateLibrary.all_gates().slice(0, crossed):
			record[gate.id] = SoloChallenge.Level.NORMAL
		var screen := GateScreen.new()
		_open(screen)
		for gate in everyone:
			await _pick(screen, gate, portrait, crossed)
		await _close(screen)


func _pick(screen: GateScreen, gate: SoloGateData, portrait: bool, crossed: int) -> void:
	var tag := "%s/越えた%d/%s" % [_side_name(portrait), crossed, gate.display_name]
	var field := screen._field
	var stand := field._stand_of(gate)
	_check_span(tag, field, stand, portrait)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = stand.position - Vector2(0.0, stand.tall * 0.3) - field.position
	field._gui_input(press)
	if screen._gate != gate:
		_audit.problems.append("%s: 器を押しても選ばれない(%s)" % [tag, screen._gate.display_name])
		return
	field.choose(gate, false)
	await _audit.check(tag, screen, portrait)
	_audit.check_buried(tag, GateField.POSE)


func _check_span(tag: String, field: GateField, stand: GateStand, portrait: bool) -> void:
	var band := field._bands[field._band_of(stand)]
	var goal := {}
	field._measure(band, goal)
	var near := INF
	for other in band.stands:
		if other != stand:
			near = minf(near, absf(goal[other].x - goal[stand].x))
	var need := MIN_SPAN.y if portrait else MIN_SPAN.x
	if near < need:
		_audit.problems.append("%s: 隣の器との間 %.0fpx < %.0fpx" % [tag, near, need])


## 3体の主それぞれで、順位の出方4通り(誰も居ない・上位に入った・圏外・サインインしていない)。
func _audit_weekly(portrait: bool) -> void:
	SoloProgress.reset_for_test()
	var screen := WeeklyBossScreen.new()
	_open(screen)
	for week in WEEKS:
		var boss := WeeklyBoss.boss_of(week)
		screen._week = week
		screen._boss = boss
		screen._stand()
		for state in STANDINGS:
			SoloProgress._entry(UID)[SoloProgress.WEEKLY] = {"week": week, "turns": 14, "hp": 3}
			var rows: Array = []
			if state != "empty":
				rows = _rows()
			if state == "ranked":
				rows[3]["uid"] = UID
			WeeklyBossBoard.set_cache_for_test(week, rows)
			screen._uid = "" if state == "signed_out" else UID
			screen._show_challenge()
			screen._standings.open(week, screen._uid)
			var tag := "%s/%s/%s" % [_side_name(portrait), boss.display_name, state]
			await _audit.check(tag, screen, portrait)
			_audit.check_buried(tag, WeeklyBossScreen.POSE)
	WeeklyBossBoard.clear_cache()
	await _close(screen)


## 反対の向きで開いてから回す。砂の面の数は縦横で違う。
func _audit_turned(portrait: bool) -> void:
	ScreenOrientation.force_portrait_for_test(not portrait)
	var screen := GateScreen.new()
	_open(screen)
	ScreenOrientation.force_portrait_for_test(portrait)
	screen.settle()
	screen.apply_orientation(portrait)
	await process_frame
	var nearest: Control = screen._view._panes.back()
	if screen._plank.get_parent().get_index() != nearest.get_index() - 1:
		_audit.problems.append("%s: 回すと、板が手前の砂のすぐ奥から外れる" % _side_name(portrait))
	await _close(screen)


func _rows() -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for i in ROWS:
		var row := {"uid": "u%d" % i, "name": "いちばん長い名前の人", "icon": ""}
		row.merge({"turns": 6 + i, "hp": 24 - i})
		rows.append(row)
	return rows


static func _side_name(portrait: bool) -> String:
	return "portrait" if portrait else "landscape"
