class_name SpellImprint
extends ColorRect
## 砂術の模様を、狙う側の砂丘へ刻む(GameDesign.md 9章「紋章の出どころ」)。
## 札からほどけた砂が降りて模様になり、模様が回り出して、そのまま効果の動きになる。
## 砂の跡と同じ層(`SandTraces`)へ置き、終わったら自分で消える。

const SHADER := preload("res://resources/shaders/sand/imprint.gdshader")
const PATTERN_PATH := "res://assets/spells/%s.png"
## 刻まれるまで・回り出してから効果が届くまで・届いた後に崩れきるまで。
const CARVE_SECONDS := 0.36
const WHIRL_SECONDS := 0.20
const FADE_SECONDS := 0.36
## 模様の大きさ。対象1体ぶんの幅と、対象の列の外へ張り出す幅、奥行きの潰れ。
const SINGLE_WIDTH := 330.0
const OVERHANG := 250.0
const FLATNESS := 0.34
const CARVE_TURN := 0.6
const WHIRL_TURN := -5.0
## 札から降りる粒と、回り出した模様から舞い上がる粒。
const FALL_GRAINS := 170
const WHIRL_GRAINS := 120
const WHIRL_PUFFS := 40
const WHIRL_SPEED := Vector2(620.0, 150.0)
const WHIRL_LIFT := 90.0
const LOW_DARKEN := 0.45

var _paint := ShaderMaterial.new()
var _stage: SandStage
var _card: CardData
var _ground: SandGround


## `from`(札の中心)から `at`(砂の上)へ刻む。`span` は対象の列の幅。
## 効果が届くまでの秒数を返す。
static func play(
	stage: SandStage, card: CardData, from: Vector2, at: Vector2, span: float
) -> float:
	var made := SpellImprint.new()
	made._stage = stage
	made._card = card
	made._ground = stage.ground_at(at.y)
	var width := SINGLE_WIDTH if span <= 0.0 else span + OVERHANG
	made.size = Vector2(width, width * FLATNESS)
	made.position = at - made.size * 0.5
	stage.traces.add_child(made)
	made._run(from, at)
	return CARVE_SECONDS + WHIRL_SECONDS


## 模様がまだ描かれていない砂術か。
static func has_pattern(card: CardData) -> bool:
	return ResourceLoader.exists(PATTERN_PATH % card.art_key())


func _run(from: Vector2, at: Vector2) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tone := SandPalette.of(HourglassForms.sand_color(_card.art_key()))
	material = _paint
	_paint.shader = SHADER
	_paint.set_shader_parameter("hi", tone.sand_hi)
	_paint.set_shader_parameter("low", (_ground.dust[1] as Color).darkened(LOW_DARKEN))
	if has_pattern(_card):
		_paint.set_shader_parameter("sdf", load(PATTERN_PATH % _card.art_key()))
	else:
		self_modulate.a = 0.0
	var colors := [tone.sand_hi, tone.sand_mid, tone.sand_low]
	var falling := SandGrains.spray(FALL_GRAINS, colors, CardView.HAND_SIZE_PX * 0.5, Vector2.ZERO)
	falling.life = CARVE_SECONDS * 0.7
	falling.size = 3.6
	_stage.grains.stream(from, at, size * Vector2(0.36, 0.30), 40.0, CARVE_SECONDS * 0.4, falling)
	_whirl(at, colors)
	var tween := create_tween()
	tween.tween_method(_carve, 0.0, 1.0, CARVE_SECONDS)
	tween.tween_method(_spin, 0.0, 1.0, WHIRL_SECONDS + FADE_SECONDS)
	tween.tween_callback(queue_free)


func _whirl(at: Vector2, colors: Array) -> void:
	for i in WHIRL_PUFFS:
		var angle := TAU * float(i) / WHIRL_PUFFS * 3.0
		var reach := 0.35 + 0.65 * fposmod(float(i) * 0.618, 1.0)
		var way := Vector2(-sin(angle) * WHIRL_SPEED.x, cos(angle) * WHIRL_SPEED.y - WHIRL_LIFT)
		var puff := SandGrains.spray(
			ceili(float(WHIRL_GRAINS) / WHIRL_PUFFS), colors, Vector2(4, 4), way
		)
		puff.spread = Vector2(90.0, 60.0)
		puff.life = 0.45
		puff.gravity = 60.0
		puff.size = 4.0
		puff.delay = CARVE_SECONDS + (WHIRL_SECONDS + FADE_SECONDS * 0.5) * float(i) / WHIRL_PUFFS
		_stage.grains.burst(at + Vector2(cos(angle), sin(angle)) * size * 0.45 * reach, puff)


func _carve(k: float) -> void:
	_paint.set_shader_parameter("show", k)
	_paint.set_shader_parameter("turn", CARVE_TURN * (1.0 - k))


func _spin(k: float) -> void:
	_paint.set_shader_parameter("turn", WHIRL_TURN * k * k)
	_paint.set_shader_parameter("show", 1.0 - k * k)
