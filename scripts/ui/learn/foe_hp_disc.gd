class_name FoeHpDisc
extends Control
## 遊び方「勝ち方」で、日の中に大きく書く相手のHP(GameDesign.md 16章)。減らされると数え下がり、0で勝ちを告げる。
## 字は日に付いていく(ほかの章から移るとき、日と一緒に昇る)。

const LEAD := "相手のHP"
const WON := "あなたの勝利"
const FADE_SECONDS := 0.25
const COUNT_SECONDS := 0.4
## 当たった日の字が左右に揺れる幅と、揺れの速さ・秒数。
const SWAY := 9.0
const SWAY_SPEED := 40.0
const SWAY_SECONDS := 0.45
## 減った数が浮き上がる高さと、秒数、消え始めるまで。
const RISE := 34.0
const RISE_SECONDS := 0.9
const GONE_AFTER := 0.6
const LOSS_RIM := 0.18
const WON_AFTER := 0.45
const WON_SECONDS := 0.3
const WON_RISE := 10.0
const WON_TRACKING := 2.0
## 当たった所から散る砂。
const SPILL := 110
const SPILL_AREA := Vector2(60.0, 40.0)
const SPILL_SPEED := Vector2(60.0, -170.0)
const SPILL_SPREAD := Vector2(420.0, 300.0)
const SPILL_SECONDS := 0.8
const SPILL_GRAIN := 4.0

var plan := Plan.new()
## 残りのHP。
var left := MatchState.INITIAL_HP
var _shown := MatchState.INITIAL_HP
var _lost := 0
var _won := 0.0
var _words := PaintedShape.new(_paint_words)
var _loss := PaintedShape.new(_paint_loss)
var _fading: Tween
var _tweens: Array[Tween] = []


## 日の真ん中から見た、字の足元と、砂時計が飛び込む先。
class Plan:
	extends RefCounted
	var lead_y := -94.0
	var lead_px := 34
	var hp_y := 62.0
	var hp_px := 196
	var won_y := 116.0
	var won_px := 34
	var target := Vector2(-60.0, 84.0)
	var loss_at := Vector2(150.0, -70.0)
	var loss_px := 62


static func portrait_plan() -> Plan:
	var made := Plan.new()
	made.lead_y = -112.0
	made.lead_px = 38
	made.hp_y = 32.0
	made.hp_px = 178
	made.won_y = 80.0
	made.won_px = 40
	made.loss_at = Vector2(170.0, -80.0)
	made.loss_px = 72
	return made


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	modulate.a = 0.0
	visible = false
	add_child(_words)
	add_child(_loss)


func _process(_delta: float) -> void:
	position = SandLand.disc_of(LessonStage.POSE)


## 数え始めの姿で出す。
func appear(lively: bool) -> void:
	for tween in _tweens:
		tween.kill()
	_tweens.clear()
	left = MatchState.INITIAL_HP
	_shown = left
	_won = 0.0
	_words.position = Vector2.ZERO
	_words.repaint()
	_loss.visible = false
	position = SandLand.disc_of(LessonStage.POSE)
	_turn(1.0, lively)


## ほかのページへ移る。いまの数のまま消す。
func leave(lively: bool) -> void:
	_turn(0.0, lively)


## 横に引いている間の濃さ。
func fade(share: float) -> void:
	if _fading != null:
		_fading.kill()
	modulate.a = share
	visible = share > 0.0


## 砂時計が飛び込む先。
func target() -> Vector2:
	return position + plan.target


func take(damage: int) -> void:
	_lost = damage
	left = maxi(left - damage, 0)
	var count := _tween()
	count.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	count.tween_method(_count_to, float(_shown), float(left), COUNT_SECONDS)
	count.parallel().tween_method(_sway, 1.0, 0.0, SWAY_SECONDS)
	_loss.repaint()
	_loss.visible = true
	_loss.modulate.a = 1.0
	_loss.position = plan.loss_at
	var rise := _tween().set_parallel()
	(
		rise
		. tween_property(_loss, "position:y", plan.loss_at.y - RISE, RISE_SECONDS)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)
	rise.tween_property(_loss, "modulate:a", 0.0, RISE_SECONDS - GONE_AFTER).set_delay(GONE_AFTER)
	if left == 0:
		_tween().tween_method(_tell_won, 0.0, 1.0, WON_SECONDS).set_delay(WON_AFTER)


## 当たった所から、日の色の砂が散る。
func spill(grains: SandGrains) -> void:
	var palette := SandPalette.today()
	var colors := [palette.disc_color, palette.accent, palette.sand_hi]
	var how := SandGrains.spray(SPILL, colors, SPILL_AREA, SPILL_SPEED)
	how.spread = SPILL_SPREAD
	how.life = SPILL_SECONDS
	how.size = SPILL_GRAIN
	grains.burst(position, how)


func _turn(to: float, lively: bool) -> void:
	if not lively:
		fade(to)
		return
	if _fading != null:
		_fading.kill()
	visible = visible or to > 0.0
	_fading = create_tween()
	_fading.tween_property(self, "modulate:a", to, FADE_SECONDS)
	_fading.tween_callback(func() -> void: visible = to > 0.0)


func _tween() -> Tween:
	var tween := create_tween()
	_tweens.append(tween)
	return tween


func _count_to(value: float) -> void:
	if roundi(value) != _shown:
		_shown = roundi(value)
		_words.repaint()


func _sway(share: float) -> void:
	_words.position.x = sin(share * SWAY_SPEED) * SWAY * share


func _tell_won(share: float) -> void:
	_won = share
	_words.repaint()


func _paint_words(shape: PaintedShape) -> void:
	var ink := SandPalette.today().ink
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	SandText.line(shape, LEAD, Vector2(0.0, plan.lead_y), plan.lead_px, ink, middle)
	SandText.line(shape, str(_shown), Vector2(0.0, plan.hp_y), plan.hp_px, ink, middle)
	if _won > 0.0:
		var at := Vector2(0.0, plan.won_y + WON_RISE * (1.0 - _won))
		SandText.title(shape, WON, at, plan.won_px, Color(ink, _won), WON_TRACKING, middle)


func _paint_loss(shape: PaintedShape) -> void:
	var font := TextGlyphs.ui_font()
	var text := str(-_lost)
	var left_align := HORIZONTAL_ALIGNMENT_LEFT
	var at := Vector2(-SandText.width_of(text, plan.loss_px) * 0.5, 0.0)
	var rim := roundi(plan.loss_px * LOSS_RIM)
	var dark := SandPalette.today().plate_low
	shape.draw_string_outline(font, at, text, left_align, -1, plan.loss_px, rim, dark)
	shape.draw_string(font, at, text, left_align, -1, plan.loss_px, SandPalette.danger)
