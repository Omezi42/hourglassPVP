class_name TodayGlass
extends Control
## 日の前に立つ「今日のカード」の砂時計(GameDesign.md 9章)。原点は足元の中央。
## 首から下の部屋へ砂が細く落ち続ける。見た目だけの流れで、量は変わらない。

## 上下の部屋に半分ずつ。半回転しても同じ姿になる。
const HALF := 0.5
const TURN_SECONDS := 0.55
const HOP := 14.0
## 足元の影。器の高さに対する、半幅と厚み。日と反対の側へ寄せる。
const SHADOW := Vector2(0.36, 0.026)
const SHADOW_SHIFT := Vector2(0.03, 0.003)
const SHADOW_ALPHA := 0.75

var height := 0.0
var _vessel := HourglassVessel.new()
var _turn_tween: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vessel)


## 今日の砂時計を、この高さで立てる。
func stand(at: Vector2, p_height: float) -> void:
	position = at
	height = p_height
	_vessel.show_form(SandPalette.today_key(), height, height * ScreenOrientation.pixel_scale())
	_set_turn(0.0)
	queue_redraw()


## くるりと半回転する。枠はそのままに、中のガラスだけが回る。
func turn_over(seconds := TURN_SECONDS) -> void:
	if _turn_tween != null and _turn_tween.is_valid():
		return
	SoundBank.play(SoundBank.Sfx.FLIP)
	_turn_tween = create_tween()
	_turn_tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.tween_method(_set_turn, 0.0, 1.0, seconds)
	_turn_tween.tween_callback(_set_turn.bind(0.0))


func _set_turn(value: float) -> void:
	_vessel.position.y = -sin(PI * clampf(value, 0.0, 1.0)) * HOP
	_vessel.pour(HALF, HALF, PI * value, 1.0 if is_zero_approx(value) else 0.0)


func _draw() -> void:
	var dark := Color(0.0, 0.0, 0.0, SHADOW_ALPHA)
	UiKit.glow(get_canvas_item(), SHADOW_SHIFT * height, SHADOW * height, dark)
