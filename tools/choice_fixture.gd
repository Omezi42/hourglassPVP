class_name ChoiceFixture
extends Control
## ソロモードを選ぶ画面を撮るための台(`tools/capture_screen_layout.gd` から使う)。
## `SoloProgress.reset_for_test()` で保存を止め、今週の遠征の板の状態(new / running / done)を再現する。
##   godot --path . res://tools/capture_screen_layout.tscn -- <出力先> <portrait|landscape> \
##     'ChoiceFixture|stage|"running"'

const RUNNING_FLOOR := 2
const RUNNING_HP := 17
const DONE_WINS := 3
const DONE_HP := 11

var _screen := ChoiceScreen.new(ChoiceScreen.Kind.SOLO)


func _ready() -> void:
	SoloProgress.reset_for_test()
	add_child(_screen)
	_screen.visible = true


func apply_orientation(portrait: bool) -> void:
	_screen.apply_orientation(portrait)


func open() -> void:
	_screen.settle()
	_screen.open()


func stage(state: String) -> void:
	var week := WeeklyExpedition.current_week()
	var run := WeeklyExpedition.create_run(week)
	if state == "running":
		run.floor = RUNNING_FLOOR
		run.hp = RUNNING_HP
		SoloProgress.save_run("", run)
	elif state == "done":
		run.wins = DONE_WINS
		run.hp = DONE_HP
		run.over = true
		SoloProgress.end_weekly_run("", run, "", false)
	_screen.open()
