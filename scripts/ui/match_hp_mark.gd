class_name MatchHpMark
extends Control
## 情報帯のHP(GameDesign.md 9章)。「大きな数字 / 上限」と、体力の溝(`SandGroove`)。
##
## 減ったぶんの砂は溝の端からこぼれ、増減の数字がその上へ浮く。残りが少なくなると数字が鼓動のように脈打つ。

const SLIDE_SECONDS := 0.35
const FLASH_SECONDS := 0.4
const FLOAT_SECONDS := 0.9
const CAP_ALPHA := 0.7
const CAP_GAP := 4.0
## ひびが1本入るHPと、2本に増えるHP。1本目からは数字も脈打つ。
const CRACK_ONE_AT := 6
const CRACK_TWO_AT := 3
const BEAT_PERIOD := 1.0
const BEAT_PERIOD_CRITICAL := 0.72
const BEAT_SECOND_AT := 0.2
const BEAT_SHARPNESS := 90.0
const BEAT_GROW := 0.08
## こぼす砂。HP1点ごとの粒の数と上限。
const SPILL_BASE := 20
const SPILL_PER_POINT := 14
const SPILL_MAX := 120
## 浮く数字。大きいダメージほど大きく・高く・橙へ寄せる。ここに達したところで最大。
const HEAVY_DAMAGE := 8.0
const FLOAT_FONT := Vector2(26.0, 46.0)
const FLOAT_RISE := Vector2(18.0, 30.0)
const FLOAT_LIFT := 8.0
const FLOAT_OUTLINE := 0.16
const FLOAT_TOP := 6.0
## 攻撃してきた駒(`CardView.STRIKE_Z_INDEX`)より手前へ描く。
const FLOAT_Z := 21

var groove := SandGroove.new()
var hp := MatchState.INITIAL_HP
var max_hp := MatchState.INITIAL_HP
var color := Color.WHITE
var is_opponent := false
## 満ちているあいだは、残りが少ない扱いにしない(上限の小さい誘導対局。GameDesign.md 18章)。
var calm := false

var _plan: MatchBandPlan
var _origin := Vector2.ZERO
var _shown := float(MatchState.INITIAL_HP)
var _started := false
var _time := 0.0
var _digits: PaintedShape
var _float: PaintedShape
var _float_amount := 0
var _slide: Tween
var _rise: Tween


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(groove)
	_digits = PaintedShape.new(_paint_digits)
	add_child(_digits)
	_float = PaintedShape.new(_paint_float)
	_float.z_index = FLOAT_Z
	_float.visible = false
	add_child(_float)
	set_process(false)


## `origin` は親の左上の画面の上の位置(座標の組は画面の上の位置で持つ)。
func place(plan: MatchBandPlan, origin: Vector2) -> void:
	_plan = plan
	_origin = origin
	var rect := plan.groove_rect()
	groove.position = rect.position - origin
	groove.size = rect.size
	_digits.position = plan.hp_at - origin
	_digits.repaint()


## 値を替える。初めて受け取った値は動かさずに出す(教材の盤面が開いた瞬間に「-6」を浮かせないため)。
func show_hp(value: int, top: int) -> void:
	if _started and value == hp and top == max_hp:
		return
	var before := hp
	hp = value
	max_hp = top
	groove.cracks = _crack_count()
	set_process(_beating())
	_digits.repaint()
	if not _started:
		_started = true
		_set_shown(float(hp))
		return
	if before != hp:
		_animate(before)
	else:
		_set_shown(float(hp))


func reset() -> void:
	for tween in [_slide, _rise]:
		if tween != null and tween.is_valid():
			tween.kill()
	hp = MatchState.INITIAL_HP
	max_hp = MatchState.INITIAL_HP
	_started = false
	_float.visible = false
	groove.reset()
	_set_shown(float(hp))
	set_process(false)
	_digits.modulate = Color.WHITE
	_digits.scale = Vector2.ONE
	_digits.repaint()


## 数字と溝を合わせた矩形(親の中の位置)。
func rect() -> Rect2:
	var digits := Rect2(
		_digits.position - Vector2(0.0, _plan.hp_font * 0.78), Vector2(1.0, _plan.hp_font * 0.82)
	)
	return digits.merge(Rect2(groove.position, groove.size))


func _process(delta: float) -> void:
	_time += delta
	var period := BEAT_PERIOD_CRITICAL if hp <= CRACK_TWO_AT else BEAT_PERIOD
	var phase := fmod(_time, period) / period
	var beat := maxf(
		exp(-BEAT_SHARPNESS * phase * phase),
		0.7 * exp(-BEAT_SHARPNESS * pow(phase - BEAT_SECOND_AT, 2.0))
	)
	_digits.scale = Vector2.ONE * (1.0 + BEAT_GROW * beat)


func _beating() -> bool:
	return hp > 0 and _crack_count() > 0


func _crack_count() -> int:
	if hp > CRACK_ONE_AT or (calm and hp == max_hp):
		return 0
	return 1 if hp > CRACK_TWO_AT else 2


func _animate(before: int) -> void:
	var lost := before - hp
	var from := groove.ratio
	if _slide != null and _slide.is_valid():
		_slide.kill()
	_slide = create_tween()
	_slide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_slide.tween_method(_set_shown, _shown, float(hp), SLIDE_SECONDS)
	_slide.parallel().tween_property(groove, "flash", 0.0, FLASH_SECONDS).from(1.0)
	if lost > 0:
		var target := float(hp) / float(maxi(max_hp, 1))
		groove.spill(maxf(from - target, 0.0) * 0.5 + target, _spill_count(lost))
	_float_amount = -lost
	_float.position = _float_start()
	_float.visible = true
	_float.modulate.a = 1.0
	_float.repaint()
	var rise := lerpf(FLOAT_RISE.x, FLOAT_RISE.y, _weight())
	if _rise != null and _rise.is_valid():
		_rise.kill()
	_rise = create_tween()
	_rise.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_rise.tween_property(_float, "position:y", _float.position.y - rise, FLOAT_SECONDS)
	_rise.parallel().tween_property(_float, "modulate:a", 0.0, FLOAT_SECONDS * 0.4).set_delay(
		FLOAT_SECONDS * 0.6
	)
	_rise.tween_callback(func() -> void: _float.visible = false)


func _spill_count(lost: int) -> int:
	return mini(SPILL_BASE + SPILL_PER_POINT * lost, SPILL_MAX)


func _set_shown(value: float) -> void:
	_shown = value
	groove.ratio = clampf(value / float(maxi(max_hp, 1)), 0.0, 1.0)


## 回復は大きさを変えない(受け身の出来事で、強調する理由がないため)。
func _weight() -> float:
	return clampf(-_float_amount / HEAVY_DAMAGE, 0.0, 1.0)


## 浮く数字の始まり。溝の中ほどの上。上がりきっても画面の上端を越えない高さまで下げる。
func _float_start() -> Vector2:
	var weight := _weight()
	var px := lerpf(FLOAT_FONT.x, FLOAT_FONT.y, weight)
	var at := groove.position + Vector2(groove.size.x * 0.5, -FLOAT_LIFT)
	var highest := FLOAT_TOP + px * 0.8 + lerpf(FLOAT_RISE.x, FLOAT_RISE.y, weight)
	at.y = maxf(at.y, highest - _origin.y)
	return at


func _paint_digits(shape: PaintedShape) -> void:
	if _plan == null:
		return
	var font := TextGlyphs.ui_font()
	var text := str(hp)
	var tint := color
	if _beating():
		tint = SandPalette.danger if is_opponent else SandPalette.health
	shape.draw_string(font, Vector2.ZERO, text, HORIZONTAL_ALIGNMENT_LEFT, -1, _plan.hp_font, tint)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _plan.hp_font).x
	shape.draw_string(
		font,
		Vector2(width + CAP_GAP, 0.0),
		"/%d" % max_hp,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		_plan.cap_font(),
		Color(color, CAP_ALPHA)
	)


func _paint_float(shape: PaintedShape) -> void:
	var weight := _weight()
	var px := int(lerpf(FLOAT_FONT.x, FLOAT_FONT.y, weight))
	var text := "+%d" % _float_amount if _float_amount > 0 else str(_float_amount)
	var tint := SandPalette.good
	if _float_amount < 0:
		tint = SandPalette.danger.lerp(SandPalette.attack.lightened(0.25), weight)
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(-width * 0.5, 0.0)
	var outline := roundi(px * FLOAT_OUTLINE)
	var ink := SandPalette.today().plate_low
	shape.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, outline, ink)
	shape.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, tint)
