class_name PuzzleBrief
extends Control
## 空に出す1問(GameDesign.md 24章)。左に題名とヒント、日の中に「相手のHP N を、この1手番で0にする」。
## 問題が替わると、数は前の値から数えて移る。

const POSE := "puzzle"
const LEAD := "相手のHP"
const GOAL := "を、この1手番で0にする"
const SWAP_SECONDS := 0.22
## 題名とヒントが入れ替わるときに、下から上がる量。
const RISE := 8.0

var _plan := Plan.new()
var _stage: PuzzleStageData
var _shown_hp := 0.0
var _words := PaintedShape.new(_paint_words)
var _count := PaintedShape.new(_paint_count)
var _swap: Tween


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var title_at := Vector2(56.0, 208.0)
	var title_px := 48
	var title_room := 830.0
	var hint_at := Vector2(56.0, 252.0)
	var hint_px := 20
	var hint_room := 830.0
	var hint_leading := 32.0
	## 日の真ん中からの、3つの字の足元の高さ。
	var lead_y := -78.0
	var lead_px := 19
	var hp_y := 36.0
	var hp_px := 116
	var goal_y := 72.0
	var goal_px := 17


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.title_at = Vector2(40.0, 186.0)
	plan.title_px = 48
	plan.title_room = 640.0
	plan.hint_at = Vector2(40.0, 296.0)
	plan.hint_px = 25
	plan.hint_room = 350.0
	plan.hint_leading = 38.0
	plan.lead_y = -82.0
	plan.lead_px = 25
	plan.hp_px = 128
	plan.hp_y = 40.0
	plan.goal_y = 80.0
	plan.goal_px = 20
	return plan


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	add_child(_count)


func compose(portrait: bool) -> void:
	_plan = _portrait_plan() if portrait else Plan.new()
	_words.repaint()
	_count.repaint()


func show_stage(stage: PuzzleStageData, moving := true) -> void:
	if stage == _stage:
		return
	_stage = stage
	if _swap != null and _swap.is_valid():
		_swap.kill()
	_words.repaint()
	if not moving:
		_set_hp(stage.foe_hp)
		_enter(1.0)
		return
	_swap = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_swap.tween_method(_enter, 0.0, 1.0, SWAP_SECONDS)
	_swap.parallel().tween_method(_set_hp, _shown_hp, float(stage.foe_hp), SWAP_SECONDS)


func _enter(gone: float) -> void:
	_words.modulate.a = gone
	_words.position.y = RISE * (1.0 - gone)


func _set_hp(value: float) -> void:
	if roundi(value) != roundi(_shown_hp):
		_count.repaint()
	_shown_hp = value


func _paint_words(shape: PaintedShape) -> void:
	if _stage == null:
		return
	var palette := SandPalette.today()
	var heading := _stage.short_title()
	var px := SandText.fit(heading, _plan.title_px, _plan.title_room)
	SandText.line(shape, heading, _plan.title_at, px, palette.text)
	var at := _plan.hint_at
	for row in SandText.paragraph(_stage.hint, _plan.hint_px, _plan.hint_room):
		SandText.line(shape, row, at, _plan.hint_px, palette.soft)
		at.y += _plan.hint_leading


func _paint_count(shape: PaintedShape) -> void:
	var ink := SandPalette.today().ink
	var at := SandLand.disc_of(POSE)
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	var hp := str(roundi(_shown_hp))
	SandText.line(shape, LEAD, at + Vector2(0.0, _plan.lead_y), _plan.lead_px, ink, middle)
	SandText.line(shape, hp, at + Vector2(0.0, _plan.hp_y), _plan.hp_px, ink, middle)
	SandText.line(shape, GOAL, at + Vector2(0.0, _plan.goal_y), _plan.goal_px, ink, middle)
