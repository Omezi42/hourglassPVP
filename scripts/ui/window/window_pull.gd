class_name WindowPull
extends Node
## 窓の板を下へ引いて閉じる手応え(GameDesign.md 9章「窓」/ Architecture.md 10.26節)。`SandWindow` が1つ付ける。
##
## 札やボタンの上から引き始めても動くように、`_input()` で受ける。引き始めたら、押しかけのボタンを取り消す。

enum Mode { REST, HELD, PULL, BACK, SINK }

## 押しただけの指のぶれと見なす長さ。一覧が送られ始める長さ(`TouchScroll.DEADZONE`)より短くする。
const SLACK := 7.0
## 離したら閉じる高さ(板の背丈に対する割合)と、払ったと見なす速さ。
const ENOUGH := 0.30
const FAST := 900.0
## 上へ、または閉じられない窓を下へ引いたときに付いてくる長さの上限と、その重さ。
const STUCK := 24.0
const STUCK_SOFT := 150.0
const PACE := 46.0
const SPRING := Vector2(300.0, 25.0)
const STEP := 1.0 / 240.0
const STILL := Vector2(0.3, 8.0)
## 離した後の速さの範囲(上へ・下へ)と、閉じるときの出だしと重み。
const SPEEDS := Vector2(-1600.0, 4200.0)
const FALL_FROM := 700.0
const FALL := 5200.0
## 手前の砂が一緒に下がり始める、板の沈み具合。
const SAND_FROM := 0.5
## 離すと閉じる所まで来たときに、後ろが明るくなる割合と秒数。
const PAST := 0.16
const PAST_SECONDS := 0.12
## 砂へ押し込まれた板の縁から、何画素ごとに砂が跳ねるか。
const DUST_EVERY := 14.0
const DUST := Vector2(4.0, 13.0)
const DUST_UP := Vector2(-46.0, -190.0)
const DUST_SIDE := 40.0
const DUST_AREA := Vector2(8.0, 5.0)
const DUST_SPREAD := Vector2(40.0, 26.0)
const DUST_LIFE := Vector2(0.25, 0.5)
const DUST_DROP := 10.0
const DUST_FULL := 1800.0
const DUST_UNTIL := 0.25
const BAR_REACH := 6.0

## 重なった窓のうち、手前の窓が受けた入力。奥の窓は同じ入力を読まない。
static var _read := 0

var _window: SandWindow
var _mode := Mode.REST
var _from := Vector2.ZERO
var _last := 0.0
var _pace := FingerPace.new()
## 板が下がっている長さと、その行き先・速さ。
var _at := 0.0
var _goal := 0.0
var _speed := 0.0
var _ran := 0.0
## 手前の砂が下がっている長さ。
var _fallen := 0.0
var _tells := false
var _past := 0.0
var _past_tween: Tween


func _init(window: SandWindow) -> void:
	_window = window


func _ready() -> void:
	set_process(false)


func _input(event: InputEvent) -> void:
	if not _window.is_open() or not _window.is_visible_in_tree():
		return
	if _read == event.get_instance_id():
		return
	_read = event.get_instance_id()
	var drags := _feel(event)
	if drags and _mode == Mode.PULL:
		get_viewport().set_input_as_handled()


## 動いた入力なら true。タッチから作られたマウスは、指の側で読んであるので数えない。
func _feel(event: InputEvent) -> bool:
	var touch := event as InputEventScreenTouch
	if touch != null and touch.index == 0:
		_press(touch.position, touch.pressed)
	var drag := event as InputEventScreenDrag
	if drag != null and drag.index == 0:
		_move(drag.position)
	var mouse := event as InputEventMouse
	if mouse != null and mouse.device != InputEvent.DEVICE_ID_EMULATION:
		var button := event as InputEventMouseButton
		if button == null:
			_move(mouse.position)
		elif button.button_index == MOUSE_BUTTON_LEFT:
			_press(button.position, button.pressed)
	return drag != null or event is InputEventMouseMotion


## 閉じ始めた窓を、引いた高さと速さから沈める。引いていなければ何もせず false。
func sink() -> bool:
	if _at <= 0.0:
		reset()
		return false
	_speed = maxf(_speed, FALL_FROM)
	_go(Mode.SINK)
	return true


## 引くのをやめて、板を立った姿へ戻す。
func reset() -> void:
	if _mode == Mode.SINK:
		return
	if _at != 0.0:
		_window.stand(1.0, 1.0, 1.0)
	_forget()


func _forget() -> void:
	_mode = Mode.REST
	_at = 0.0
	_goal = 0.0
	_speed = 0.0
	_tell(false)
	set_process(false)


func _go(mode: Mode) -> void:
	_mode = mode
	set_process(true)


func _press(at: Vector2, pressed: bool) -> void:
	if not pressed:
		if _mode == Mode.PULL:
			_let_go()
		elif _mode == Mode.HELD:
			_mode = Mode.REST if _at == 0.0 else Mode.BACK
		return
	if _mode != Mode.REST and _mode != Mode.BACK:
		return
	if not _grips(at) or _taken(_window, at):
		return
	_mode = Mode.HELD
	_from = at - Vector2(0.0, _at)
	_last = at.y
	_pace.start()


## 砂の上に出ている板の面か。
func _grips(at: Vector2) -> bool:
	return at.y < _window._crest() and _window._plate.get_global_rect().has_point(at)


## 横に動かす目盛り・入力欄・送りの棒と、途中まで送ってある一覧の上では引かない。
func _taken(node: Node, at: Vector2) -> bool:
	for child in node.get_children():
		var part := child as Control
		if part == null or not part.visible:
			continue
		if part.get_global_rect().has_point(at):
			if part is SandDial or part is LineEdit:
				return true
			if part is ScrollContainer and _sends(part, at):
				return true
		if _taken(part, at):
			return true
	return false


static func _sends(scroll: ScrollContainer, at: Vector2) -> bool:
	var bar := scroll.get_v_scroll_bar()
	var on_bar := bar.is_visible_in_tree() and bar.get_global_rect().grow(BAR_REACH).has_point(at)
	return on_bar or scroll.scroll_vertical > 0


func _move(at: Vector2) -> void:
	if _mode != Mode.HELD and _mode != Mode.PULL:
		return
	_pace.move(at.y - _last)
	_last = at.y
	var gone := at - _from
	if _mode == Mode.HELD:
		var by := gone - Vector2(0.0, _at)
		if by.length() < SLACK:
			return
		if absf(by.x) > absf(by.y) or by.y < 0.0:
			_mode = Mode.REST if _at == 0.0 else Mode.BACK
			return
		_from.y += SLACK
		gone.y -= SLACK
		_start()
	_goal = gone.y
	if gone.y < 0.0 or not _window.can_leave():
		_goal = signf(gone.y) * STUCK * _window.unit * (1.0 - exp(-absf(gone.y) / STUCK_SOFT))


func _start() -> void:
	_window._stop()
	_window.propagate_notification(Control.NOTIFICATION_SCROLL_BEGIN)
	_window.propagate_call(&"hide_now")
	_go(Mode.PULL)


func _let_go() -> void:
	var run := _pace.now()
	var goes := _goal > _window.standing() * ENOUGH if absf(run) < FAST else run > 0.0
	_speed = clampf(run, SPEEDS.x, SPEEDS.y)
	_go(Mode.BACK)
	if goes and _window.can_leave():
		_at = maxf(_at, 1.0)
		_window.dismiss()
	if _mode == Mode.BACK:
		_tell(false)


func _process(delta: float) -> void:
	var was := _at
	match _mode:
		Mode.PULL:
			_pace.tick(delta)
			_at = lerpf(_at, _goal, 1.0 - exp(-PACE * delta))
			_tell(_window.can_leave() and _at > _window.standing() * ENOUGH)
		Mode.BACK:
			_spring(delta)
		Mode.SINK:
			_speed += FALL * delta
			_at += _speed * delta
			if _at >= _window.depth():
				_forget()
				_window._risen = 0.0
				_window._gone()
				return
	_place()
	if _mode == Mode.BACK and absf(_at) < STILL.x and absf(_speed) < STILL.y:
		reset()
	_puff_for(_at - was, delta)


func _spring(delta: float) -> void:
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		_speed += (-_at * SPRING.x - _speed * SPRING.y) * step
		_at += _speed * step
		left -= step


func _place() -> void:
	var risen := 1.0 - _at / _window.depth()
	var sand := 1.0 - _slip() * (1.0 - risen)
	_fallen = SandWindow.SAND_RISE * _window.unit * (1.0 - sand)
	_window.stand(risen, sand, clampf(risen, 0.0, 1.0) * (1.0 - PAST * _past))


## 手前の砂が、板と一緒に下がる割合。板がほとんど沈むまでは動かさない。
func _slip() -> float:
	return smoothstep(SAND_FROM, 1.0, _at / _window.depth()) if _mode == Mode.SINK else 0.0


## 離すと閉じる所まで来たら、閉じる字が砂色になって太い線が入り、後ろが一段明るくなる。
func _tell(on: bool) -> void:
	if on == _tells:
		return
	_tells = on
	var word := _window.leave_word()
	if word != null:
		word.chosen = on
		word.modulate = SandPalette.today().accent if on else Color.WHITE
	if _past_tween != null and _past_tween.is_valid():
		_past_tween.kill()
	var light := func(value: float) -> void: _past = value
	_past_tween = create_tween()
	_past_tween.tween_method(light, _past, 1.0 if on else 0.0, PAST_SECONDS)


func _puff_for(by: float, delta: float) -> void:
	_ran += maxf(by, 0.0)
	if _ran > DUST_EVERY and _slip() < DUST_UNTIL:
		_ran = 0.0
		_puff(clampf(by / delta / DUST_FULL, 0.0, 1.0))


## 砂へ押し込まれた板の幅から、砂が跳ねる。
func _puff(hard: float) -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.sand_low]
	var unit := _window.unit
	var plate := _window._plate
	var line := _window._crest() + _fallen + DUST_DROP
	for i in roundi(lerpf(DUST.x, DUST.y, hard)):
		var share := randf_range(-1.0, 1.0)
		var up := lerpf(DUST_UP.x, DUST_UP.y, hard * randf()) * unit
		var push := Vector2(DUST_SIDE * share, up)
		var spray := SandGrains.spray(1, [colors.pick_random()], DUST_AREA, push)
		spray.spread = DUST_SPREAD * unit
		spray.life = randf_range(DUST_LIFE.x, DUST_LIFE.y)
		var x := plate.position.x + plate.size.x * (0.5 + share * 0.5)
		_window._grains.burst(Vector2(x, line), spray)
