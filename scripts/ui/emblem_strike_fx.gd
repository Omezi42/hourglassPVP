class_name EmblemStrikeFx
extends Control
## 設置効果・砂術・余砂の演出(GameDesign.md 9章)。
## **そのカードの影(紋章)が砂になって対象へ飛び、働きかける。**
##
## 型(`CardEnums.EffectVisualStyle`)で飛び方と砂の色が変わる。
## - STRIKE(打撃): 弧を描いて飛び、当たると弾ける
## - DESCEND(恵与): 低い山なりで舞い降り、足元に明るい波紋が広がる
## - DRAIN(払拭): 直進し、くすんだ波紋が足元へ縮む
## - SPIN(反転): 回転しながら飛ぶ。対象が返るのは `CardUnitFx.play_flip()` が担う
## - RECALL(回収): 直進して対象を包む
## - PULSE(静止): 飛ばず、その場でほどけて波紋だけを残す
##
## 出どころ(`CardEnums.EffectOrigin`)で飛び始めが変わる。駒は `UnitWindupFx` が起こした影がそのまま飛び、
## 砂術は模様が砂に刻まれて動き出し(`SpellImprint`)、余砂は小山から影が立つ。
##
## 全体に効く効果は対象の数だけ同時に飛ばす(進みは全部で1つ)。

signal impact
signal finished

const FLIGHT_STRIKE := 0.17
const FLIGHT_DESCEND := 0.34
const FLIGHT_DRAIN := 0.18
const FLIGHT_SPIN := 0.26
## その場でほどけるまでの溜め。
const FLIGHT_PULSE := 0.14
const SETTLE := 0.16
## 余砂の影が小山から立ち上がるまで(器が崩れきるのを待つ)と、立つ高さ。
const LINGER_WAIT := 0.30
const LINGER_RISE := 0.22
const LINGER_LIFT := 78.0
const SHADOW_SIDE := 115.0
const ARC := 50.0
const ARC_DESCEND := 26.0
## 影が起き上がったときの傾き(`UnitWindupFx` と同じ)と、当たる瞬間の傾き。
const LEAN_FROM := -0.5
const LEAN_TO := 1.2
const SPIN_TURNS := 1.5
const WRAP_SCALE := 1.5
## 尾を引く粒・当たって弾ける粒。対象が多いときは1体ぶんを減らす。
const TAIL_GRAINS := 80
const HIT_GRAINS := 90
const SOFT_GRAINS := 34
const PULSE_GRAINS := 60
const HIT_PUSH := 260.0
const HIT_RIPPLE := 120.0
const SOFT_RIPPLE := 132.0
const DULL := Color(0.60, 0.58, 0.62)
const PALE := Color(0.84, 0.92, 1.0)

## 砂粒と跡の道具(`CardMatchArrange` が渡す)。
var stage: SandStage

var _style: int = CardEnums.EffectVisualStyle.STRIKE
var _card: CardData
var _flights: Array[Flight] = []
var _tween: Tween


## 1体ぶんの行き先。
class Flight:
	extends RefCounted
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	## 対象の足元。相手の体力の溝を狙うときは `Vector2.INF`。
	var foot := Vector2.INF
	## 対象の駒の縮尺。
	var zoom := 1.0
	var shadow: Sprite2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func play(card: CardData, flights: Array[Flight], style: int, origin: int) -> void:
	_drop_shadows()
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_style = style
	_card = card
	_flights = flights
	_tween = create_tween()
	match origin:
		CardEnums.EffectOrigin.SPELL:
			_open_spell()
		CardEnums.EffectOrigin.DEATH:
			_raise_from_heap()
			_fly()
		_:
			_fly()
	_tween.tween_callback(_on_impact)
	_tween.tween_interval(SETTLE)
	_tween.tween_callback(_on_finished)


## 砂術: 模様が砂に刻まれ、回り出した瞬間に効果が届く。対象を取らないものはその場で弾けるだけ。
func _open_spell() -> void:
	if _style == CardEnums.EffectVisualStyle.PULSE:
		_tween.tween_interval(FLIGHT_PULSE)
		return
	var low := Vector2.INF
	var high := -Vector2.INF
	for flight in _flights:
		var foot := flight.foot
		if foot == Vector2.INF:
			foot = _dune_under(flight.to)
		low = low.min(foot)
		high = high.max(foot)
	var at := (low + high) * 0.5
	_tween.tween_interval(SpellImprint.play(stage, _card, _flights[0].from, at, high.x - low.x))
	for flight in _flights:
		flight.from = at
		if flight.foot == Vector2.INF:
			_pour_toward(at, flight.to)


## 体力の溝を狙う砂術の模様を刻む所(その側の砂丘のまん中)。
func _dune_under(groove: Vector2) -> Vector2:
	var layout := CardMatchLayout.current()
	var opponent := groove.y < layout.rail_y()
	var row := layout.slot_foot(opponent, 0)
	return Vector2(layout.table_rect.get_center().x, row.y - CardView.STAT_RADIUS)


func _pour_toward(from: Vector2, to: Vector2) -> void:
	var how := SandGrains.spray(TAIL_GRAINS, _colors(), Vector2(90, 24), Vector2.ZERO)
	how.life = SpellImprint.WHIRL_SECONDS
	how.delay = SpellImprint.CARVE_SECONDS - how.life * 0.5
	how.size = 3.8
	stage.grains.stream(from, to, Vector2(60, 5), 60.0, SpellImprint.WHIRL_SECONDS * 0.5, how)


## 余砂: 砕けた小山から影が立つ。
func _raise_from_heap() -> void:
	_tween.tween_interval(LINGER_WAIT)
	var feet: Array[Vector2] = []
	for flight in _flights:
		feet.append(flight.from)
		flight.from -= Vector2(0.0, LINGER_LIFT)
	_tween.tween_callback(_cast_shadows)
	_tween.tween_method(_stand_up.bind(feet), 0.0, 1.0, LINGER_RISE)


func _stand_up(k: float, feet: Array[Vector2]) -> void:
	var up := ease(k, 0.4)
	for i in _flights.size():
		var shadow := _flights[i].shadow
		shadow.position = feet[i].lerp(_flights[i].from, up)
		shadow.modulate.a = minf(k * 2.0, 1.0)
		shadow.rotation = LEAN_FROM * k


func _fly() -> void:
	if _style == CardEnums.EffectVisualStyle.PULSE:
		_tween.tween_interval(FLIGHT_PULSE)
		return
	_tween.tween_callback(_cast_shadows)
	_tween.tween_callback(_trail)
	_tween.tween_method(_set_progress, 0.0, 1.0, _flight_seconds())


func _cast_shadows() -> void:
	for flight in _flights:
		if flight.shadow != null:
			continue
		flight.shadow = CardUnitFx.shadow_of(_card, SHADOW_SIDE * flight.zoom)
		flight.shadow.modulate = _tint(flight.shadow.modulate)
		flight.shadow.position = flight.from
		flight.shadow.rotation = LEAN_FROM
		add_child(flight.shadow)


## 飛ぶ道すじに砂を散らす。
func _trail() -> void:
	var share := _share(TAIL_GRAINS)
	for flight in _flights:
		var how := SandGrains.spray(share, _colors(), Vector2(24, 30) * flight.zoom, Vector2.ZERO)
		how.spread = Vector2(60, 60)
		how.life = 0.35
		how.gravity = 200.0
		how.size = 3.2
		stage.grains.trail(_flight_seconds(), _at.bind(flight), how)


func _flight_seconds() -> float:
	match _style:
		CardEnums.EffectVisualStyle.DESCEND:
			return FLIGHT_DESCEND
		CardEnums.EffectVisualStyle.DRAIN, CardEnums.EffectVisualStyle.RECALL:
			return FLIGHT_DRAIN
		CardEnums.EffectVisualStyle.SPIN:
			return FLIGHT_SPIN
	return FLIGHT_STRIKE


## 進み `k` での影の位置。
func _at(k: float, flight: Flight) -> Vector2:
	var arc := 0.0
	var along := k * k
	match _style:
		CardEnums.EffectVisualStyle.STRIKE, CardEnums.EffectVisualStyle.SPIN:
			arc = ARC
		CardEnums.EffectVisualStyle.DESCEND:
			arc = ARC_DESCEND
			along = smoothstep(0.0, 1.0, k)
	return flight.from.lerp(flight.to, along) - Vector2(0.0, arc * sin(k * PI))


func _set_progress(k: float) -> void:
	for flight in _flights:
		var shadow := flight.shadow
		shadow.position = _at(k, flight)
		match _style:
			CardEnums.EffectVisualStyle.SPIN:
				shadow.rotation = LEAN_FROM + TAU * SPIN_TURNS * k
			CardEnums.EffectVisualStyle.STRIKE:
				shadow.rotation = lerpf(LEAN_FROM, LEAN_TO, k * k)
			_:
				shadow.rotation = LEAN_FROM * (1.0 - k)


func _on_impact() -> void:
	for flight in _flights:
		_land(flight)
	impact.emit()


## 届いた瞬間の砂。型ごとに、弾ける・降り積もる・縮む・包むを描き分ける。
func _land(flight: Flight) -> void:
	var here := flight.to
	match _style:
		CardEnums.EffectVisualStyle.STRIKE:
			var push := (flight.to - flight.from).normalized() * HIT_PUSH
			var hit := SandGrains.spray(_share(HIT_GRAINS), _colors(), Vector2(26, 34), push)
			hit.spread = Vector2(620, 520)
			hit.life = 0.5
			hit.size = 3.8
			stage.grains.burst(here, hit)
			_ripple(flight, HIT_RIPPLE, false)
		CardEnums.EffectVisualStyle.DESCEND:
			_settle_softly(flight, -70.0)
			_ripple(flight, SOFT_RIPPLE, false)
		CardEnums.EffectVisualStyle.DRAIN:
			_settle_softly(flight, 40.0)
			_ripple(flight, SOFT_RIPPLE, true)
		CardEnums.EffectVisualStyle.RECALL:
			_wrap_up(flight)
			_ripple(flight, SOFT_RIPPLE, true)
			return
		CardEnums.EffectVisualStyle.SPIN:
			_settle_softly(flight, -20.0)
		CardEnums.EffectVisualStyle.PULSE:
			var puff := SandGrains.spray(PULSE_GRAINS, _colors(), Vector2(30, 24), Vector2(0, -80))
			puff.spread = Vector2(320, 200)
			puff.life = 0.5
			puff.gravity = 500.0
			stage.grains.burst(flight.from, puff)
			_ripple(flight, SOFT_RIPPLE, false)
	_drop_shadow(flight)


func _settle_softly(flight: Flight, speed: float) -> void:
	var how := SandGrains.spray(_share(SOFT_GRAINS), _colors(), Vector2(34, 40), Vector2(0, speed))
	how.spread = Vector2(130, 90)
	how.life = 0.6
	how.gravity = 220.0
	if flight.foot != Vector2.INF:
		how.floor_y = flight.foot.y
	stage.grains.burst(flight.to, how)


## 回収: 影が膨らんで対象を包み、そのまま消える。
func _wrap_up(flight: Flight) -> void:
	var shadow := flight.shadow
	if shadow == null:
		return
	flight.shadow = null
	var tween := shadow.create_tween().set_parallel()
	tween.tween_property(shadow, "scale", shadow.scale * WRAP_SCALE, SETTLE)
	tween.tween_property(shadow, "modulate:a", 0.0, SETTLE)
	tween.chain().tween_callback(shadow.queue_free)


func _ripple(flight: Flight, radius: float, inward: bool) -> void:
	if flight.foot == Vector2.INF:
		return
	var colors := _colors()
	var lit: Color = colors[0]
	var dark: Color = colors[2].darkened(SandTraces.DARK_SHADE)
	if _style == CardEnums.EffectVisualStyle.STRIKE:
		stage.traces.ripple(stage.ground_at(flight.foot.y), flight.foot, radius * flight.zoom)
		return
	stage.traces.tinted_ripple(
		flight.foot, radius * flight.zoom, lit, dark, SandTraces.RIPPLE_SECONDS, inward
	)


func _on_finished() -> void:
	_drop_shadows()
	_flights = []
	_card = null
	finished.emit()


func _drop_shadow(flight: Flight) -> void:
	if flight.shadow != null:
		flight.shadow.queue_free()
		flight.shadow = null


func _drop_shadows() -> void:
	for flight in _flights:
		_drop_shadow(flight)


## 対象が多いほど1体ぶんの粒を減らす(砂粒の上限を1回で使い切らないため)。
func _share(count: int) -> int:
	return maxi(roundi(count / sqrt(float(_flights.size()))), 1)


## 型ごとの砂の色。払拭はくすませ、回収は淡い水色へ寄せる。
func _colors() -> Array:
	var tone := SandPalette.of(HourglassForms.sand_color(_card.art_key()))
	return [_tint(tone.sand_hi), _tint(tone.sand_mid), _tint(tone.sand_low)]


func _tint(color: Color) -> Color:
	return tint(color, _style)


## 型の色へ寄せる(カードの演出も同じ色を使う)。
static func tint(color: Color, style: int) -> Color:
	match style:
		CardEnums.EffectVisualStyle.DRAIN:
			return color.lerp(DULL * color.get_luminance() * 1.3, 0.75)
		CardEnums.EffectVisualStyle.RECALL:
			return color.lerp(PALE, 0.7)
		CardEnums.EffectVisualStyle.DESCEND:
			return color.lightened(0.22)
	return color
