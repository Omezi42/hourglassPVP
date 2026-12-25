extends SandMove
## ワンドの設置(GameDesign.md 9章): 駒の頭上に砂が集まって杖になり、先をくるりと回して砂の輪を描く。
## 振り下ろすと輪が味方の頭上へ飛び、器をくぐって足元へ落ち、明るい波紋になる。

const FORM := 0.20
const TWIRL := 0.20
const FLY := 0.24
const DROP := 0.15
const FADE_OUT := 0.16
const SIDE := 110.0
## 像の中の、杖の手元と先。
const GRIP := Vector2(0.44, 0.40)
const TIP := Vector2(-0.10, -0.16)
## 杖の太さの半分と長さ(モチーフの絵の、まわりの星を外すため)。
const STICK := Vector2(0.13, 0.88)
const HELD := Vector2(26.0, 62.0)
## 描くあいだの手元の回り方と、傾き(回す・振りかぶる・振り下ろす)。
const STIR := Vector2(12.0, 7.0)
const STIR_LEAN := 0.22
const COCKED := 0.62
const SWUNG := -0.55
## 輪の半径・厚み・粒の数と大きさ。
const HOOP := 46.0
const HOOP_TALL := 5.0
const HOOP_GRAINS := 260
const HOOP_GRAIN := 3.0
const HOOP_TILT := 0.42
const ARC := 46.0
## 輪がかぶさる高さ(足元から)。
const HEAD := 158.0
const TAIL := 60
const VEIL := Vector2(400.0, 300.0)

var _wand: SandFigure
var _hoop: SandWhirl
## 輪がくぐるあいだ、器の向こうへ回った半分を隠す窓。
var _veil: Control
var _hand := Vector2.ZERO
var _thrown := Vector2.ZERO
## 左の味方へ振るなら1、右なら-1。
var _way := 1.0


func impact_at() -> float:
	return FORM + TWIRL + FLY + DROP


func duration() -> float:
	return impact_at() + FADE_OUT


func top_extent() -> float:
	return (SIDE * 0.56 + HELD.y + HOOP * 0.3) * zoom


func prepare() -> void:
	_shape()


func _shape() -> SandShape:
	var along := (TIP - GRIP).normalized()
	return SandForms.trimmed(
		card,
		func(at: Vector2) -> bool:
			var out := at - GRIP
			return absf(out.cross(along)) < STICK.x and out.dot(along) < STICK.y
	)


func open() -> void:
	_way = 1.0 if targets[0].x <= from.x else -1.0
	_hand = overhead(HELD.y) + Vector2(HELD.x * _way * zoom, 0.0)
	_wand = figure(SIDE * zoom, _hand, from, GRIP, _shape())
	_wand.scale.x = _way
	_thrown = _tip(COCKED, _hand)
	_hoop = SandWhirl.make(
		HOOP_GRAINS, colors, HOOP_TALL * zoom, Vector2.ONE * HOOP * zoom, HOOP_GRAIN
	)
	_veil = Control.new()
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.size = VEIL * zoom
	_veil.add_child(_hoop)
	keep(_veil)
	var tail := spray(TAIL, Vector2(HOOP, HOOP * 0.3) * zoom, Vector2.ZERO, Vector2(40, 40))
	tail.gravity *= 0.2
	tail.life = 0.34 * pace
	tail.size = 2.6
	tail.delay = (FORM + TWIRL) * pace
	stage.grains.trail(FLY * pace, _flown, tail)


func _tip(angle: float, hand: Vector2) -> Vector2:
	return hand + ((TIP - GRIP) * SIDE * zoom * Vector2(_way, 1.0)).rotated(angle * _way)


func _flown(k: float) -> Vector2:
	var head := feet[0] - Vector2(0.0, HEAD * zoom)
	# 奥の列では、体力の数字の上を通らないように低く飛ばす。
	var arc := maxf(ARC * zoom - lowered, 0.0)
	return _thrown.lerp(head, ease(k, 0.75)) - Vector2(0.0, arc * sin(k * PI))


func pose(t: float) -> void:
	var stir := phase(t, FORM * 0.7, TWIRL + FORM * 0.3)
	var round := stir * TAU
	var hand := _hand + Vector2(sin(round) * _way, 1.0 - cos(round)) * STIR * zoom
	var angle := STIR_LEAN * sin(round) + COCKED * smoothstep(0.55, 1.0, stir)
	angle = lerpf(angle, SWUNG, ease(phase(t, FORM + TWIRL, 0.10), 0.5))
	_wand.gather = phase(t, 0.0, FORM * 1.2)
	_wand.position = hand
	_wand.rotation = angle * _way
	_wand.blow_toward(Vector2(-30.0 * _way, 20.0), 70.0)
	_wand.loose = phase(t, FORM + TWIRL + 0.10, 0.24)
	_place_hoop(t, _tip(angle, hand), stir)


func _place_hoop(t: float, tip: Vector2, drawn: float) -> void:
	var gone := phase(t, impact_at(), FADE_OUT)
	var fall := phase(t, FORM + TWIRL + FLY, DROP)
	var fly := phase(t, FORM + TWIRL, FLY)
	_hoop.turn(t, 1.0, minf(drawn * 2.0, 1.0) * (1.0 - gone))
	_hoop.rotation = -HOOP_TILT * _way * sin(fly * PI)
	var at := tip
	var grown := lerpf(0.15, 0.8, drawn)
	if fly > 0.0:
		at = _flown(fly) + Vector2(0.0, HEAD * zoom * pow(fall, 1.7))
		grown = lerpf(0.8, 1.15, fly) + 0.8 * gone
	_hoop.scale = Vector2.ONE * grown
	_veil.clip_contents = fall > 0.0 and gone <= 0.0
	_veil.position = at - Vector2(_veil.size.x * 0.5, 0.0)
	_hoop.position = at - _veil.position


func struck() -> void:
	bless(0)
