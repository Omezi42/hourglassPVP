class_name DeckStand
extends Node2D
## 砂丘に立つ砂時計1種(GameDesign.md 9章「デッキ一覧」)。砂の面の奥の層に置き、`rise` で砂から出入りする。
## 動かすのは位置だけで、描くのは大きさが変わったときの1度だけ。

## 立っているときに砂へ隠れる足元と、足りないカードが埋もれている割合。
const FOOT := 0.03
const LACKING := 0.46
## 沈みきるまでに下がる量(器の上に付くコストの印のぶん)。
const GONE := 1.16
const HOVER_RISE := 0.07
const COST_AT := Vector2(-0.34, -0.93)
const COST_RADIUS := 0.135
const DIM := 0.55

var card: CardData
## 器の足元が触れる尾根の点。
var spot := Vector2.ZERO
var _tall := 0.0
var _shows_cost := false
var _lacking := false
var _rise := 1.0
var _hover := 0.0
var _hover_tween: Tween


func _init(p_card: CardData, shows_cost: bool, lacking: bool) -> void:
	card = p_card
	_shows_cost = shows_cost
	_lacking = lacking


func settle(at: Vector2, tall: float) -> void:
	spot = at
	_tall = tall
	queue_redraw()
	_lay()


## 0 = 砂の下、1 = 立っている。
func rise(amount: float) -> void:
	_rise = amount
	_lay()


func hover(on: bool) -> void:
	if _hover_tween != null and _hover_tween.is_valid():
		_hover_tween.kill()
	_hover_tween = create_tween()
	_hover_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_hover_tween.tween_method(_set_hover, _hover, 1.0 if on else 0.0, UiPalette.DUR_HOVER)


## 砂の上に見えている範囲(親の座標)。
func body() -> Rect2:
	var wide := _tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	var shown := _tall * (1.0 - _sunk())
	return Rect2(spot - Vector2(wide * 0.5, shown), Vector2(wide, shown))


func _sunk() -> float:
	return LACKING if _lacking else FOOT


func _set_hover(value: float) -> void:
	_hover = value
	_lay()


func _lay() -> void:
	var down := lerpf(GONE, _sunk() - HOVER_RISE * _hover, _rise)
	position = spot + Vector2(0.0, down * _tall)


func _draw() -> void:
	if card == null:
		return
	var palette := SandPalette.today()
	var tint := palette.far_shade.lerp(Color.WHITE, DIM) if _lacking else Color.WHITE
	SandMarks.likeness(self, Vector2.ZERO, _tall, card, tint)
	if _shows_cost:
		var at := COST_AT * _tall
		var font := TextGlyphs.ui_font()
		SandMarks.number(
			self,
			font,
			at,
			_tall * COST_RADIUS,
			card.cost,
			SandPalette.cost,
			palette.plate_low,
			true
		)
