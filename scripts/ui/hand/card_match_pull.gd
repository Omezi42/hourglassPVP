class_name CardMatchPull
extends RefCounted
## 自分の駒を引く操作(GameDesign.md 9章「操作」)。手前へ引けば器が回って反転、相手の側へ引けば矢印が伸びて攻撃。
## 離すまでは2つを行き来できる。指で回した駒は、決まった後もここが回しきる(`turned()`)。

enum Phase { NONE, GRIP, TWIST, AIM }

## 引いたと見なす動き。手前へ引いたと見なす、横の動きに対する比。
const SLACK := 9.0
const TWIST_LEAN := 0.55
## 攻撃から反転へ替わるのに要る、手前への引き。
const SWITCH := 18.0
## 引ききる長さと、砂の重みで倒れる所・戻る所の差。
const REACH := 92.0
const REACH_PORTRAIT := 118.0
const TIP := 0.5
const TIP_BACK := 0.07
## 倒れる前は指に付いて重く、倒れた後はほとんど回りきって、残りを指が決める。
const HEAVY := 0.80
const TIPPED := 0.86
## 回るばね(硬さ, 抵抗)。倒れた後は速く、わずかに行き過ぎる。
const SPRING := Vector2(300.0, 30.0)
const SPRING_TIPPED := Vector2(420.0, 24.0)
const STEP := 1.0 / 120.0
const MAX_DELTA := 1.0 / 15.0
const LIFT := 13.0
const LANDED := 0.97
const RETURNED := 0.012
## 引いたぶんだけ満ちる足元の輪。
const RING_SCALE := 1.32
const RING_WIDTH := 4.0
const RING_ALPHA := 0.55
const RING_NOTCHES := 24
const RING_POINTS := 40
## 狙う相手の側への身の乗り出し。
const LEAN_REACH := 220.0
const LEAN_SHIFT := 7.0
const LEAN_TURN := 420.0
const LEAN_MAX := 0.13
const BUZZ_TIP := 16
const BUZZ_REFUSED := 20
## 押さえて読んだと見なす長さ。離しても選ばない。
const READ_SECONDS := 0.27

var _screen: Control
var _phase := Phase.NONE
var _slot := -1
var _from := Vector2.ZERO
var _time := 0.0
## 狙っている相手(`CardMatchSelection.NO_HOVER` / `FACE` / 相手の枠)。
var _aimed := CardMatchSelection.NO_HOVER
## 回っている駒。指が離れても、回しきる・戻りきるまで残る。
var _turning: CardView
var _turning_slot := -1
var _angle := 0.0
var _angle_speed := 0.0
var _angle_goal := 0.0
var _tipped := false
## 反転の手が通り、行き先が決まった。
var _decided := false
var _ring := PaintedShape.new(_paint_ring)
var _ring_notch := 0


## `floor_layer` は駒より下、砂の面のすぐ上の層。
func _init(screen: Control, floor_layer: Control) -> void:
	_screen = screen
	_ring.visible = false
	floor_layer.add_child(_ring)


func active() -> bool:
	return _phase != Phase.NONE


## 相手を狙って引いている最中か(「反転」ボタンを出さない)。
func aiming() -> bool:
	return _phase == Phase.AIM


## 押したまま動かしていないか(タッチは、このあいだ駒を読む)。
func rests(at: Vector2) -> bool:
	return _phase == Phase.NONE or (_phase == Phase.GRIP and at.distance_to(_from) < SLACK)


## 自分の駒をつまんだ。
func grip(slot: int, at: Vector2) -> void:
	settle()
	_phase = Phase.GRIP
	_slot = slot
	_from = at
	_time = 0.0
	_view().pressed_down = true


func _view() -> CardView:
	return _screen.view_at(_screen.my_side, _slot)


## 押したままの指の動き。
func pull(at: Vector2) -> void:
	var way := at - _from
	match _phase:
		Phase.GRIP:
			if way.length() >= SLACK:
				_choose_way(way)
		Phase.TWIST:
			if way.y < -SLACK and _can_attack():
				_begin_aim()
			else:
				_twist(way)
		Phase.AIM:
			if way.y > SWITCH and way.y > absf(way.x) and _can_flip():
				_end_aim()
				_begin_twist()
			else:
				_lean(at)
				_aim_at(_target_under(at))


func _choose_way(way: Vector2) -> void:
	_view().pressed_down = false
	if way.y > absf(way.x) * TWIST_LEAN:
		if _can_flip():
			_begin_twist()
			return
	elif _can_attack():
		_begin_aim()
		return
	# どちらにも動かせない。
	RefuseShake.play_in_place(_view())
	CardMatchGesture.buzz(BUZZ_REFUSED)
	_phase = Phase.NONE


func _can_flip() -> bool:
	var tutorial: CardMatchTutorial = _screen._tutorial
	return (
		_screen._my_turn()
		and _screen.state.can_flip(_screen.my_side, _slot)
		and tutorial.gate_board_select(_slot)
		and tutorial.gate_flip_confirm()
	)


func _can_attack() -> bool:
	var unit: CardInstance = _screen.state.board[_screen.my_side][_slot]
	return (
		_screen._my_turn()
		and unit != null
		and unit.can_attack()
		and _screen._tutorial.gate_board_select(_slot)
	)


## 離した。引いていたなら true(押しただけの扱いにしない)。
func release() -> bool:
	var was := _phase
	_phase = Phase.NONE
	if was == Phase.NONE:
		return _slot >= 0 and _forget()
	_view().pressed_down = false
	match was:
		Phase.TWIST:
			_view().held = false
			if _tipped:
				_screen.selection.clear()
				# `refresh()` は重ねて呼ばない(`CardMatchTouch.attack()` と同じ理由)。
				_screen._perform(MatchAction.flip(_screen.my_side, _slot))
			if not _decided:
				_turn_back()
		Phase.AIM:
			var target := _aimed
			var slot := _slot
			if target == CardMatchSelection.NO_HOVER:
				_refuse_under()
				_end_aim()
				_screen.selection.clear()
				_screen.refresh()
			else:
				_end_aim()
				if not _screen.touch.attack(slot, target):
					_screen.selection.clear()
					_screen.refresh()
		Phase.GRIP:
			_forget()
			return TouchInput.active and _time > READ_SECONDS
	_forget()
	return true


func _forget() -> bool:
	_slot = -1
	return true


## 決めずにやめる。描き直し(`refresh()`)は呼び出し側がする。
func let_go() -> void:
	var was := _phase
	_phase = Phase.NONE
	if was == Phase.NONE:
		_slot = -1
		return
	_view().pressed_down = false
	_view().held = false
	if was == Phase.TWIST:
		_turn_back()
	elif was == Phase.AIM:
		_end_aim()
		_screen.selection.clear()
	_slot = -1


# --- 反転 -----------------------------------------------------------------


func _begin_twist() -> void:
	settle()
	_phase = Phase.TWIST
	_screen._reader.hide_now()
	if not _screen.selection.is_empty():
		_screen.selection.clear()
		_screen.refresh()
	_turning = _view()
	_turning_slot = _slot
	_turning.held = true
	_turning._pose.pop()
	_tipped = false
	_angle = 0.0
	_angle_speed = 0.0
	_ring.position = _turning.motion.foot()
	_ring_notch = 0
	_ring.visible = true
	_ring.repaint()


## 半分までは指に付いてきて重い。越えると砂の重みで倒れ、数字が反転後の値に替わる。
func _twist(way: Vector2) -> void:
	var reach := REACH_PORTRAIT if CardMatchLayout.current().portrait else REACH
	var k := clampf(way.y / reach, 0.0, 1.0)
	var over := k > (TIP - TIP_BACK if _tipped else TIP)
	if over != _tipped:
		_tipped = over
		SoundBank.play(SoundBank.Sfx.HOVER)
		CardMatchGesture.buzz(BUZZ_TIP)
		_turning.stats.show_turned(over)
		if over:
			_screen._stage.puff(_turning.motion.foot())
		_ring.repaint()
	_angle_goal = lerpf(TIPPED, 1.0, k) if over else HEAVY * k


## 回さずに戻す。
func _turn_back() -> void:
	if _turning == null:
		return
	_turning.stats.show_turned(false)
	_tipped = false
	_angle_goal = 0.0


## 反転が決まった。指で回していた駒なら、続きを回しきって true(砂の筋の演出は要らない)。
func turned(side: int, slot: int) -> bool:
	if side != _screen.my_side or slot != _turning_slot or not _tipped:
		return false
	_turning.stats.hold(_screen.state.board[side][slot])
	_angle_goal = 1.0
	_decided = true
	_turning.motion.beat.emit(CardUnitFx.Beat.FLIP, 0)
	return true


func tick(delta: float) -> void:
	if active():
		_time += delta
	if _turning == null:
		return
	var spring := SPRING_TIPPED if _tipped else SPRING
	var steps := maxi(ceili(minf(delta, MAX_DELTA) / STEP), 1)
	var dt := minf(delta, MAX_DELTA) / steps
	for i in steps:
		_angle_speed += ((_angle_goal - _angle) * spring.x - _angle_speed * spring.y) * dt
		_angle += _angle_speed * dt
	_turning.art_layer.turn = PI * _angle
	_turning.art_layer.lift = LIFT * sin(clampf(_angle, 0.0, 1.0) * PI)
	var notch := roundi(clampf(_angle, 0.0, 1.0) * RING_NOTCHES)
	if notch != _ring_notch:
		_ring_notch = notch
		_ring.repaint()
	if _phase == Phase.TWIST:
		return
	_ring.visible = false
	var there := _angle > LANDED if _decided else absf(_angle) < RETURNED
	if there:
		settle()


## 回っている途中の駒を、行き先の姿で止める。
func settle() -> void:
	if _turning == null:
		return
	var view := _turning
	_turning = null
	_turning_slot = -1
	_ring.visible = false
	view.held = _phase == Phase.AIM
	if _decided:
		view.motion.finish_flip()
	else:
		view.art_layer.turn = 0.0
		view.art_layer.lift = 0.0
		view.stats.show_turned(false)
	_angle = 0.0
	_angle_speed = 0.0
	_angle_goal = 0.0
	_tipped = false
	_decided = false


func _paint_ring(shape: PaintedShape) -> void:
	if _turning == null:
		return
	var radius := CardView.HOLLOW_RADIUS * RING_SCALE * _turning.base_scale
	var color := SandPalette.select if _tipped else Color(SandPalette.today().ink, RING_ALPHA)
	var filled := float(_ring_notch) / RING_NOTCHES
	for side: float in [-1.0, 1.0]:
		var arc := PackedVector2Array()
		for i in RING_POINTS + 1:
			var angle := PI * (0.5 - filled * i / RING_POINTS)
			arc.append(Vector2(cos(angle) * side, sin(angle)) * radius)
		if filled > 0.0:
			ShapePaint.polyline(shape.get_canvas_item(), arc, color, RING_WIDTH, true)


# --- 攻撃 -----------------------------------------------------------------


func _begin_aim() -> void:
	if _phase == Phase.TWIST:
		_turn_back()
	_phase = Phase.AIM
	_screen._reader.hide_now()
	_screen.selection.select_board(_slot)
	_screen.refresh()
	var view := _view()
	view.held = true
	view._pose.pop()
	_screen.drag_arrow.begin(CardFlipBeam.unit_center(view))


## 狙うのをやめる・決める。矢印と身構えを戻す。
func _end_aim() -> void:
	var view := _view()
	var hit := _aimed != CardMatchSelection.NO_HOVER
	_aim_at(CardMatchSelection.NO_HOVER)
	_screen.drag_arrow.end(hit)
	view.held = false
	view.art_layer.pose(Vector2.ZERO, 0.0)


func _lean(at: Vector2) -> void:
	var view := _view()
	var to := at - CardFlipBeam.unit_center(view)
	var k := clampf(to.length() / LEAN_REACH, 0.0, 1.0)
	var turn := clampf(to.x / LEAN_TURN, -LEAN_MAX, LEAN_MAX) * k
	view.art_layer.pose(to.normalized() * LEAN_SHIFT * k, turn)


## 指の下にある、狙える相手。駒は光っているものだけ、体力の溝は狙えるときだけ。
func _target_under(at: Vector2) -> int:
	var gesture: CardMatchGesture = _screen._gesture
	if _screen.foe_bar.targetable and gesture.on_face():
		return CardMatchSelection.FACE
	var under := gesture.unit_at(at)
	if under.is_empty() or under.side == _screen.my_side:
		return CardMatchSelection.NO_HOVER
	var view: CardView = _screen.view_at(under.side, under.slot)
	return under.slot if view.selected else CardMatchSelection.NO_HOVER


func _aim_at(target: int) -> void:
	if target == _aimed:
		return
	_aimed = target
	_screen._targets.on_left()
	_screen._pointer.set_hover_target(target)
	if target == CardMatchSelection.NO_HOVER:
		_screen.drag_arrow.set_aim(false)
		return
	CardMatchGesture.buzz(CardMatchGesture.BUZZ_GRAB)
	SoundBank.play(SoundBank.Sfx.HOVER)
	if target == CardMatchSelection.FACE:
		_screen.drag_arrow.set_aim(true, _screen.foe_bar.hp_badge_global_center())
		return
	var view: CardView = _screen.view_at(MatchState.other_side(_screen.my_side), target)
	_screen._targets.on_hovered(view)
	_screen.drag_arrow.set_aim(true, CardFlipBeam.unit_center(view))


## 守護がいて狙えない駒の上で離した。
func _refuse_under() -> void:
	var under: Dictionary = _screen._gesture.unit_at(_screen._gesture.pointer)
	if not under.is_empty() and under.side != _screen.my_side:
		_screen.touch.refuse_target(_slot, under.slot)
