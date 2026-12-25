class_name TodayGlass
extends Control
## 日の前に立つ「今日のカード」の砂時計(GameDesign.md 9章)。原点は足元の中央。
## 首から下の部屋へ砂が細く落ち続ける。見た目だけの流れで、量は変わらない。
##
## `hold()` でつないだ範囲の上では、枠はそのままに、中のガラスが指に付いて回る。
## 角度は1つの値で、つかんでいる間はばね、離すと重みのある振り子として動く。

## 上下の部屋に半分ずつ。半回転しても同じ姿になる。
const HALF := 0.5
const TURN_SECONDS := 0.55
## 足元の影。器の高さに対する、半幅と厚み。日と反対の側へ寄せる。
const SHADOW := Vector2(0.36, 0.026)
const SHADOW_SHIFT := Vector2(0.03, 0.003)
const SHADOW_ALPHA := 0.75
## 持ち上げた高さと、影が薄れて広がる割合・触れたときの傾き。
const LIFT := 8.0
const SHADOW_FADE := 0.35
const SHADOW_SPREAD := 0.10
const LEAN := 0.05
const LIFT_PACE := 26.0
const LEAN_PACE := 18.0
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
## これより速ければ、つかんだときに押したのではなく止めたと見なす。
const CATCH := 1.0
## 立ち直ったときに足元から砂が出る速さの範囲。
const THUD := Vector2(2.0, 9.0)
## 首の砂が流れ始める傾き。
const FLOW_TILT := 0.10
const DUST := 8
const DUST_PUSH := Vector2(120.0, -70.0)
const DUST_SPREAD := Vector2(90.0, 50.0)
const DUST_SIDE := 0.20

var height := 0.0
var _vessel := HourglassVessel.new()
var _grains := SandGrains.new()
var _turn_tween: Tween
var _tap: SandTap
var _angle := 0.0
var _speed := 0.0
## 指が引いた角度(重みを掛ける前)。
var _goal := 0.0
var _sway := 0.0
var _gripped := false
var _dragged := false
var _from := Vector2.ZERO
var _last := Vector2.ZERO
var _side := -1.0
var _lift := 0.0
var _lean := 0.0
## つかんでから、返る音をまだ鳴らしていない。
var _silent := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vessel)
	add_child(_grains)


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


## この範囲の上で、つかんで回せるようにする。押しただけなら半回転する。
func hold(tap: SandTap) -> void:
	_tap = tap
	tap.gui_input.connect(_on_input)
	tap.button_down.connect(_on_down)
	tap.pressed.connect(turn_over)
	tap.felt.connect(set_process.bind(true))
	tap.visibility_changed.connect(_let_go)


## 今日の砂時計を、この高さで立てる。
func stand(at: Vector2, p_height: float) -> void:
	position = at
	height = p_height
	_vessel.show_form(SandPalette.today_key(), height, height * ScreenOrientation.pixel_scale())
	if not _is_turning() and not is_processing():
		_angle = 0.0
	_pose()


## くるりと半回転する。枠はそのままに、中のガラスだけが回る。
func turn_over(seconds := TURN_SECONDS) -> void:
	if _is_turning():
		return
	SoundBank.play(SoundBank.Sfx.FLIP)
	var base := roundf(_angle / PI) * PI
	_speed = 0.0
	_turn_tween = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.tween_property(self, "_angle", base + PI, seconds).from(base)
	_turn_tween.tween_callback(_dust)
	set_process(true)


## 首の位置(この部品の中)。
func neck() -> Vector2:
	var form := HourglassForms.form(_vessel.art_key)
	return (form.neck - Vector2(0.0, HourglassForms.FOOT_Y)) * _vessel.scale + _vessel.position


func _is_turning() -> bool:
	return _turn_tween != null and _turn_tween.is_valid()


func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT:
		if button.pressed:
			_grip(_tap.global_position + button.position)
		else:
			_release()
		return
	var motion := event as InputEventMouseMotion
	if motion != null and _gripped:
		_pull(_tap.global_position + motion.position)


## 回っている途中を止めた指は、押した扱いにしない。
func _on_down() -> void:
	if _dragged:
		_refuse_press()


func _refuse_press() -> void:
	_tap.notification(Control.NOTIFICATION_SCROLL_BEGIN)


func _grip(at: Vector2) -> void:
	_gripped = true
	_silent = true
	_from = at
	_last = at
	_sway = 0.0
	_side = -1.0 if (at - global_position - neck()).y <= 0.0 else 1.0
	_dragged = absf(_speed) > CATCH
	if _is_turning():
		_turn_tween.kill()
		_dragged = true
	_goal = _unweigh(_angle)
	set_process(true)


func _pull(at: Vector2) -> void:
	if not _dragged:
		if at.distance_to(_from) < SLACK:
			return
		_dragged = true
		_refuse_press()
	var by := at - _last
	var arm := at - global_position - neck()
	var least := height * ARM
	var gone := clampf(arm.length() / least, 0.0, 1.0)
	if gone < 1.0:
		arm = Vector2(0.0, _side * least).lerp(arm, gone * 0.5)
	var turned := arm.cross(by) / maxf(arm.length_squared(), least * least)
	_goal += turned
	_sway = lerpf(_sway, turned * SWAY_RATE, SWAY_BLEND)
	_last = at


func _release() -> void:
	_gripped = false
	if _dragged:
		_speed = clampf(_sway, -MAX_SPEED, MAX_SPEED)


## 隠れると離した知らせが届かない。
func _let_go() -> void:
	if not _tap.is_visible_in_tree():
		_gripped = false


static func _weigh(goal: float) -> float:
	return goal - WEIGHT * sin(2.0 * goal)


static func _unweigh(angle: float) -> float:
	var goal := angle
	for i in UNWEIGH_STEPS:
		goal -= (_weigh(goal) - angle) / (1.0 - 2.0 * WEIGHT * cos(2.0 * goal))
	return goal


func _process(delta: float) -> void:
	if not _is_turning():
		_swing(delta)
	var free := not _gripped and not _is_turning() and absf(_speed) < CATCH
	var up := 1.0 if _gripped else minf(absf(sin(_angle)), 0.6)
	var lean := _tap._hover if free and _tap != null else 0.0
	_lift = lerpf(_lift, up, 1.0 - exp(-delta * LIFT_PACE))
	_lean = lerpf(_lean, lean, 1.0 - exp(-delta * LEAN_PACE))
	if free and absf(sin(_angle)) < 0.002 and absf(_speed) < 0.02:
		_angle = 0.0
		_speed = 0.0
		if _lift < 0.01 and absf(_lean - lean) < 0.01:
			_lift = 0.0
			_lean = lean
			set_process(false)
	_pose()


func _swing(delta: float) -> void:
	var before := _angle
	var falling := absf(_speed)
	var left := delta
	while left > 0.0:
		var step := minf(left, STEP)
		_speed += _push() * step
		_angle += _speed * step
		left -= step
	if _silent and floorf(before / PI - 0.5) != floorf(_angle / PI - 0.5):
		_silent = false
		SoundBank.play(SoundBank.Sfx.FLIP)
	var stood := floorf(before / PI) != floorf(_angle / PI)
	if stood and not _gripped and falling > THUD.x and falling < THUD.y:
		_dust()


func _push() -> float:
	if _gripped and _dragged:
		return (_weigh(_goal) - _angle) * FOLLOW.x - _speed * FOLLOW.y
	var energy := 0.5 * _speed * _speed + GRAVITY * pow(sin(_angle), 2.0)
	var drag := REST_DRAG if energy < GRAVITY else RUN_DRAG
	return -GRAVITY * sin(2.0 * _angle) - _speed * drag


func _pose() -> void:
	_vessel.position.y = -LIFT * _lift
	_vessel.rotation = LEAN * _lean
	var flow := clampf(1.0 - absf(sin(_angle)) / FLOW_TILT, 0.0, 1.0)
	_vessel.pour(HALF, HALF, fposmod(_angle, PI), flow)
	queue_redraw()


## 立ち直った足元から砂が出る。
func _dust() -> void:
	var palette := SandPalette.today()
	for way: float in [-1.0, 1.0]:
		var push := DUST_PUSH * Vector2(way, 1.0)
		var colors := [palette.sand_hi, palette.accent]
		var spray := SandGrains.spray(DUST, colors, Vector2(20.0, 2.0), push)
		spray.spread = DUST_SPREAD
		spray.life = 0.45
		spray.size = 2.6
		spray.floor_y = 6.0
		_grains.burst(Vector2(way * height * DUST_SIDE, -2.0), spray)


func _draw() -> void:
	var dark := Color(0.0, 0.0, 0.0, SHADOW_ALPHA * (1.0 - SHADOW_FADE * _lift))
	var at := SHADOW_SHIFT * height * (1.0 + _lift)
	UiKit.glow(get_canvas_item(), at, SHADOW * height * (1.0 + SHADOW_SPREAD * _lift), dark)
