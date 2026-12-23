class_name ChoiceFixture
extends Control
## ソロモードを選ぶ画面を撮るための台(`tools/capture_screen_layout.gd` から使う)。
## `SoloProgress.reset_for_test()` で保存を止め、関門と今週の主の板の状態(new / some / done)を再現する。
##   godot --path . res://tools/capture_screen_layout.tscn -- <出力先> <portrait|landscape> \
##     'ChoiceFixture|stage|"some"'

const SOME_GATES := 5
const DONE_TURNS := 9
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
	var gates := SoloGateLibrary.all_gates()
	var crossed := 0
	if state == "some":
		crossed = SOME_GATES
	elif state == "done":
		crossed = gates.size()
	for gate in gates.slice(0, crossed):
		var one := SoloChallenge.at_gate(gate, SoloChallenge.Level.NORMAL, [])
		SoloProgress.record_win("", one, DONE_TURNS, DONE_HP)
	if state == "done":
		var weekly := SoloChallenge.of_week(GameWeek.current(), [])
		SoloProgress.record_win("", weekly, DONE_TURNS, DONE_HP)
	_screen.open()
