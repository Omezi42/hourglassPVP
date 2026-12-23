class_name AlmanacGlass
extends SandTap
## 日の前に立つ、選んだ1枚(GameDesign.md 9章「砂時計図鑑」)。押すと枠はそのままに中のガラスが半回転する。
## 砂の量はそのカードの体力と攻撃力。砂術と、形がまだ無いカードは絵だけで、裏返らない。

const TILT := 0.05
const HOP := 14.0
const TURN_SECONDS := 0.55
const FALL_SECONDS := 0.26
const FADE_SECONDS := 0.16
const SETTLE_SECONDS := 0.14
const SETTLE_RISE := 0.03
const DUST := 90
const DUST_LIFE := 0.8
const DUST_VELOCITY := Vector2(0.0, -30.0)
const DUST_SPREAD := Vector2(150.0, 90.0)
## 押せる幅(高さに対する比)。
const WIDE := 0.66
const SPELL_TILT := -0.04

var card: CardData
var _tall := 0.0
var _vessel: HourglassVessel
var _picture := PaintedShape.new(_paint_picture)
var _grains := SandGrains.new()
## 上と下の部屋の砂。裏返すたびに入れ替わる。
var _sand := Vector2.ZERO
var _turn: Tween
var _show: Tween


func _init() -> void:
	super()
	add_child(_picture)
	add_child(_grains)
	pressed.connect(turn_over)
	felt.connect(_lean)


## 足元の中央と高さ。
func arrange(foot: Vector2, tall: float) -> void:
	_tall = tall
	size = Vector2(tall * WIDE, tall)
	position = foot - Vector2(size.x * 0.5, tall)
	_picture.position = _foot()
	if card != null:
		stand(card)


## 器の範囲(画面の上)。
func body_rect() -> Rect2:
	var wide := _tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	return Rect2(global_position + _foot() - Vector2(wide * 0.5, _tall), Vector2(wide, _tall))


## 動かさずに、このカードを立てる。
func stand(p_card: CardData) -> void:
	_clear()
	card = p_card
	disabled = not HourglassForms.has_vessel(card.art_key())
	mouse_default_cursor_shape = CURSOR_ARROW if disabled else CURSOR_POINTING_HAND
	_picture.visible = disabled
	_picture.modulate.a = 1.0
	_picture.repaint()
	if disabled:
		return
	_vessel = HourglassVessel.new()
	_vessel.show_form(card.art_key(), _tall, _tall * ScreenOrientation.pixel_scale())
	_vessel.position = _foot()
	add_child(_vessel)
	move_child(_vessel, 0)
	_sand = Vector2(card.initial_health(), card.initial_attack)
	_set_turn(0.0)


## いまの1枚が砂に崩れて消える。
func leave() -> void:
	card = null
	disabled = true
	_stop(_turn)
	_stop(_show)
	if _vessel == null:
		_show = create_tween()
		_show.tween_property(_picture, "modulate:a", 0.0, FADE_SECONDS)
		return
	var gone := _vessel
	_vessel = null
	var tween := gone.create_tween()
	tween.tween_property(gone, "crumble", 1.0, FALL_SECONDS).from(0.001)
	tween.tween_callback(gone.queue_free)
	var palette := SandPalette.of(HourglassForms.sand_color(gone.art_key))
	var colors := [palette.sand_hi, palette.sand_mid, palette.sand_low]
	var area := Vector2(_tall * 0.2, _tall * 0.4)
	var spray := SandGrains.spray(DUST, colors, area, DUST_VELOCITY)
	spray.spread = DUST_SPREAD
	spray.life = DUST_LIFE
	_grains.burst(_foot() - Vector2(0.0, _tall * 0.45), spray)


## 飛んできた1枚が、日の前へ着く。
func arrive(p_card: CardData) -> void:
	stand(p_card)
	SoundBank.play(SoundBank.Sfx.PLACE_LIGHT)
	_show = create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	_show.tween_method(_set_drop, 1.0, 0.0, SETTLE_SECONDS)


## くるりと半回転する。
func turn_over() -> void:
	if _vessel == null or (_turn != null and _turn.is_valid()):
		return
	SoundBank.play(SoundBank.Sfx.FLIP)
	_turn = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN_OUT)
	_turn.tween_method(_set_turn, 0.0, 1.0, TURN_SECONDS)
	_turn.tween_callback(_turned)


func _turned() -> void:
	_sand = Vector2(_sand.y, _sand.x)
	_set_turn(0.0)


func _set_turn(value: float) -> void:
	_vessel.position.y = _tall - sin(PI * clampf(value, 0.0, 1.0)) * HOP
	var still := is_zero_approx(value)
	var flow := 1.0 if still and _sand.x > 0.0 else 0.0
	_vessel.pour_stats(_sand.x, _sand.y, card.total_sand, PI * value, flow)


func _set_drop(value: float) -> void:
	var at := _foot() - Vector2(0.0, _tall * SETTLE_RISE * value)
	_picture.position = at
	if _vessel != null:
		_vessel.position = at


func _lean() -> void:
	if _vessel != null:
		_vessel.rotation = TILT * _hover


func _foot() -> Vector2:
	return Vector2(size.x * 0.5, _tall)


func _clear() -> void:
	_stop(_turn)
	_stop(_show)
	if _vessel != null:
		_vessel.queue_free()
		_vessel = null


static func _stop(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()


func _paint_picture(shape: PaintedShape) -> void:
	if card != null and not HourglassForms.has_vessel(card.art_key()):
		AlmanacPiece.paint(shape, _tall, card, SPELL_TILT)
