class_name TodayGlass
extends Control
## 日の前に立つ「今日のカード」の砂時計(GameDesign.md 9章)。原点は足元の中央。
## 首から下の部屋へ砂が細く落ち続ける。見た目だけの流れで、量は変わらない。
## `hold()` でつないだ範囲の上では、枠はそのままに、中のガラスが指に付いて回る(`GlassSwing`)。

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
const LEAN_PACE := 18.0
const SETTLED := 0.01

var height := 0.0
var _vessel := HourglassVessel.new()
var _grains := SandGrains.new()
var _swing := GlassSwing.new()
var _tap: SandTap
var _lean := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vessel)
	add_child(_grains)
	_swing.woke.connect(set_process.bind(true))
	_swing.tipped.connect(SoundBank.play.bind(SoundBank.Sfx.FLIP))
	_swing.landed.connect(dust)


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


## この範囲の上で、つかんで回せるようにする。押しただけなら半回転する。
func hold(tap: SandTap) -> void:
	_tap = tap
	_swing.hold(tap, func() -> Vector2: return global_position + neck() - tap.global_position)
	tap.pressed.connect(turn_over)
	tap.felt.connect(set_process.bind(true))


## 今日の砂時計を、この高さで立てる。
func stand(at: Vector2, p_height: float) -> void:
	position = at
	height = p_height
	_swing.tall = height
	_vessel.show_form(SandPalette.today_key(), height, height * ScreenOrientation.pixel_scale())
	_pose()


## くるりと半回転する。枠はそのままに、中のガラスだけが回る。
func turn_over(seconds := TURN_SECONDS) -> void:
	if _swing.is_flipping():
		return
	SoundBank.play(SoundBank.Sfx.FLIP)
	_swing.flip(self, seconds).tween_callback(dust)


## 首の位置(この部品の中)。
func neck() -> Vector2:
	var form := HourglassForms.form(_vessel.art_key)
	return (form.neck - Vector2(0.0, HourglassForms.FOOT_Y)) * _vessel.scale + _vessel.position


func _process(delta: float) -> void:
	_swing.advance(delta)
	var lean := _tap._hover if _swing.is_free() and _tap != null else 0.0
	_lean = lerpf(_lean, lean, 1.0 - exp(-delta * LEAN_PACE))
	if _swing.is_still():
		_swing.settle()
		if _swing.lift < SETTLED and absf(_lean - lean) < SETTLED:
			_swing.lift = 0.0
			_lean = lean
			set_process(false)
	_pose()


func _pose() -> void:
	_vessel.position.y = -LIFT * _swing.lift
	_vessel.rotation = LEAN * _lean
	_vessel.pour(HALF, HALF, _swing.lean(), _swing.flow())
	queue_redraw()


## 足元から砂を出す。
func dust() -> void:
	GlassSwing.kick(_grains, Vector2.ZERO, height)


## 立っている所が動いて、中のガラスが揺れる。つかんでいる・返っている途中なら何もしない。
func jolt(speed: float) -> void:
	if not _swing.is_free():
		return
	_swing.speed += speed
	_swing.woke.emit()


func _draw() -> void:
	var lift := _swing.lift
	var dark := Color(0.0, 0.0, 0.0, SHADOW_ALPHA * (1.0 - SHADOW_FADE * lift))
	var at := SHADOW_SHIFT * height * (1.0 + lift)
	UiKit.glow(get_canvas_item(), at, SHADOW * height * (1.0 + SHADOW_SPREAD * lift), dark)
