class_name GlassSwing
extends RefCounted
## 首を軸に、指へ付いて回るガラスの角度(Architecture.md 10.24節)。ホームの今日の砂時計・図鑑の大きい1枚・
## 封をした砂時計が使う。つかんでいる間はばね、離すと重みのある振り子として動く。描くのは持ち主。

## つかんだ・押されたので、動き始める。
signal woke
## つかんでから、初めて横倒しを越えた。
signal tipped
## 離した後、足元から砂が出る速さで立ち直った。
signal landed

## 押しただけの指のぶれと見なす長さ。
const SLACK := 6.0
## 首からこれより近い所をつまんだときは、この長さの柄を持ったものとして回す(高さに対する比)。
const ARM := 0.20
## 砂の重み。立っている近くでは重く、横倒しを越えると先へ倒れる。
const WEIGHT := 0.32
const UNWEIGH_STEPS := 12
## 指へ付いてくるばね(強さ・粘り)と、離した後の重み・減り方・速さの上限。
const FOLLOW := Vector2(620.0, 42.0)
const GRAVITY := 62.0
const RUN_DRAG := 1.5
const REST_DRAG := 9.0
const MAX_SPEED := 24.0
## 指の速さをならす割合と、その基準のコマ数。
const SWAY_BLEND := 0.45
const SWAY_RATE := 60.0
const STEP := 1.0 / 240.0
## これより速いか傾いていれば、つかんだときに押したのではなく止めたと見なす。
const CATCH := 1.0
const CATCH_TILT := 0.10
const THUD := Vector2(2.0, 9.0)
## 止まったと見なす傾きと速さ。
const STILL := Vector2(0.002, 0.02)
## 上下の部屋を入れ替える傾き。立ち直る直前に替えると、揺り戻しで行き来しない。
const TURNED := PI * 0.97
## 首の砂が流れ始める傾き。
const FLOW_TILT := 0.10
## 持ち上がる速さと、離した後に傾きで浮く量の上限。
const LIFT_PACE := 26.0
const LIFT_LOOSE := 0.6
const DUST := 8
const DUST_PUSH := Vector2(120.0, -70.0)
const DUST_SPREAD := Vector2(90.0, 50.0)
const DUST_AREA := Vector2(20.0, 2.0)
const DUST_LIFE := 0.45
const DUST_SIZE := 2.6
const DUST_SIDE := 0.20
const DUST_FLOOR := 6.0

## 器の高さ。
var tall := 0.0
var angle := 0.0
var speed := 0.0
## 持ち上がっている割合。
var lift := 0.0
var held := false
## 指が引いた(押しただけではない)。
var dragged := false
## 返り終えた回数。奇数なら上下の部屋が入れ替わっている。
var turns := 0
## 指が引いた角度(重みを掛ける前)。
var _goal := 0.0
var _sway := 0.0
var _from := Vector2.ZERO
var _last := Vector2.ZERO
var _side := -1.0
## つかんでから、まだ横倒しを越えていない。
var _fresh := false
var _flip: Tween


## この範囲の上で、つかんで回せるようにする。`neck` はその範囲から見た首の位置を返す。
func hold(tap: SandTap, neck: Callable) -> void:
	var refuse := func() -> void: tap.notification(Control.NOTIFICATION_SCROLL_BEGIN)
	tap.gui_input.connect(
		func(event: InputEvent) -> void:
			if feel(event, neck.call()):
				refuse.call()
	)
	# 回っている途中を止めた指は、押した扱いにしない。
	tap.button_down.connect(
		func() -> void:
			if dragged:
				refuse.call()
	)
	# 隠れると、離した知らせが届かない。
	tap.visibility_changed.connect(
		func() -> void:
			if not tap.is_visible_in_tree():
				held = false
	)


## 受けた入力を渡す。`neck` は受けた側から見た首の位置。引き始めたときだけ true。
func feel(event: InputEvent, neck: Vector2) -> bool:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grip(button.position - neck)
		elif held:
			_release()
		return false
	var motion := event as InputEventMouseMotion
	return motion != null and held and _pull(motion.position - neck)


## 半回転する。押しただけのとき。
func flip(owner: Node, seconds: float) -> Tween:
	var base := roundf(angle / PI) * PI
	speed = 0.0
	_flip = owner.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	_flip.tween_property(self, "angle", base + PI, seconds).from(base)
	woke.emit()
	return _flip


func is_flipping() -> bool:
	return _flip != null and _flip.is_valid()


## 誰も触れておらず、ほぼ止まっている。
func is_free() -> bool:
	return not held and not is_flipping() and absf(speed) < CATCH


func is_still() -> bool:
	return is_free() and absf(sin(angle)) < STILL.x and absf(speed) < STILL.y


## まっすぐ立て直す。上下の部屋が入れ替わっていたら true。
func settle() -> bool:
	if is_flipping():
		_flip.kill()
	var odd := is_upturned()
	angle = 0.0
	speed = 0.0
	turns = 0
	return odd


func is_upturned() -> bool:
	return posmod(turns, 2) == 1


## 最後に返り終えた姿からの傾き。
func lean() -> float:
	return angle - turns * PI


## 首を流れる砂の量(0〜1)。まっすぐ立っているときだけ流れる。
func flow() -> float:
	if absf(lean()) > PI * 0.5:
		return 0.0
	return clampf(1.0 - absf(sin(angle)) / FLOW_TILT, 0.0, 1.0)


func advance(delta: float) -> void:
	if not is_flipping():
		_run(delta)
	if absf(lean()) > TURNED:
		turns = roundi(angle / PI)
	var up := 1.0 if held else minf(absf(sin(angle)), LIFT_LOOSE)
	lift = lerpf(lift, up, 1.0 - exp(-delta * LIFT_PACE))


## 立ち直った足元から出る砂。
static func kick(grains: SandGrains, foot: Vector2, height: float) -> void:
	var palette := SandPalette.today()
	for way: float in [-1.0, 1.0]:
		var push := DUST_PUSH * Vector2(way, 1.0)
		var colors := [palette.sand_hi, palette.accent]
		var spray := SandGrains.spray(DUST, colors, DUST_AREA, push)
		spray.spread = DUST_SPREAD
		spray.life = DUST_LIFE
		spray.size = DUST_SIZE
		spray.floor_y = foot.y + DUST_FLOOR
		grains.burst(foot + Vector2(way * height * DUST_SIDE, -2.0), spray)


func _grip(at: Vector2) -> void:
	held = true
	_fresh = true
	_from = at
	_last = at
	_sway = 0.0
	_side = -1.0 if at.y <= 0.0 else 1.0
	dragged = absf(speed) > CATCH or absf(sin(angle)) > CATCH_TILT
	if is_flipping():
		_flip.kill()
		dragged = true
	_goal = _unweigh(angle)
	woke.emit()


func _pull(at: Vector2) -> bool:
	var began := not dragged
	if began and at.distance_to(_from) < SLACK:
		return false
	dragged = true
	var by := at - _last
	var arm := at
	var least := tall * ARM
	var gone := clampf(arm.length() / least, 0.0, 1.0)
	if gone < 1.0:
		arm = Vector2(0.0, _side * least).lerp(arm, gone * 0.5)
	var turned := arm.cross(by) / maxf(arm.length_squared(), least * least)
	_goal += turned
	_sway = lerpf(_sway, turned * SWAY_RATE, SWAY_BLEND)
	_last = at
	return began


func _release() -> void:
	held = false
	if dragged:
		speed = clampf(_sway, -MAX_SPEED, MAX_SPEED)


static func _weigh(goal: float) -> float:
	return goal - WEIGHT * sin(2.0 * goal)


static func _unweigh(at: float) -> float:
	var goal := at
	for i in UNWEIGH_STEPS:
		goal -= (_weigh(goal) - at) / (1.0 - 2.0 * WEIGHT * cos(2.0 * goal))
	return goal


func _run(delta: float) -> void:
	var before := angle
	var falling := absf(speed)
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		speed += _push() * step
		angle += speed * step
		left -= step
	if _fresh and floorf(before / PI - 0.5) != floorf(angle / PI - 0.5):
		_fresh = false
		tipped.emit()
	var stood := floorf(before / PI) != floorf(angle / PI)
	if stood and not held and falling > THUD.x and falling < THUD.y:
		landed.emit()


func _push() -> float:
	if held and dragged:
		return (_weigh(_goal) - angle) * FOLLOW.x - speed * FOLLOW.y
	var energy := 0.5 * speed * speed + GRAVITY * pow(sin(angle), 2.0)
	var drag := REST_DRAG if energy < GRAVITY else RUN_DRAG
	return -GRAVITY * sin(2.0 * angle) - speed * drag
