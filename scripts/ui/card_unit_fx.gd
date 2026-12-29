class_name CardUnitFx
extends RefCounted
## 場の駒の動き(GameDesign.md 9章「演出」)。砂から立つ・傷つく・砕ける・沈む・反転する・砂が落ちる。
##
## 描くのは器(`CardArtLayer`)と、砂粒・砂に残る跡(`SandStage`)だけ。体力などの値は `CardView` が持ち、
## ここは段取りと「いま見せている砂の量」だけを持つ。`stage` の無い置き場所(教材の盤面)では器だけが動く。

## 動きの節目。音(`CardMatchSound`)が、見えている動きに合わせて鳴らすために受ける。
## `amount` は、立つ・据わるなら重さの段、滑るなら詰めた尺か、被ダメージならその量。
signal beat(kind: Beat, amount: int)

enum Beat { RISE, LAND, RUN, SETTLE, HURT, CRUMBLE, MELT, FILM, RECALL, FLIP, FLIPPED }
## 着地の重さ(GameDesign.md 9章「着地の重さはコストで3段」)。
enum Weight { LIGHT, MID, HEAVY }

const LIGHT_LAND_DURATION := 0.24
const LAND_DURATION := 0.30
const HEAVY_LAND_DURATION := 0.36
## 着地の重さの段の境目(コスト)。
const LIGHT_MAX_COST := 2
const HEAVY_MIN_COST := 6
## 着地で広がる波紋と舞う砂の量(重さの段ごと)。
const LAND_RIPPLES: Array[float] = [92.0, 118.0, 150.0]
const LAND_GRAINS: Array[int] = [14, 28, 46]
## 手から下ろした器: 浮いた高さが `SET_DOWN_LIFT` のときの落ちる秒数と、足元で沈む深さ(重さの段ごと)。
const SET_DOWN_SECONDS := 0.085
const SET_DOWN_LIFT := 15.0
const SET_DOWN_SQUASH: Array[float] = [0.06, 0.09, 0.13]
const SQUASH_SECONDS := 0.22
const RISE_RIPPLE := 96.0
const RISE_GRAINS := 80
const RISE_OVERSHOOT := 0.05
## 器の高さに対する、頭・上の部屋・下の部屋の位置と、体の半幅。
const HEAD := 0.92
const UPPER_ROOM := 0.62
const LOWER_ROOM := 0.27
const HALF_BODY := 0.30
## 被弾。
const HURT_SECONDS := 0.24
const HURT_LEAN := 0.10
const HURT_PUSH := 11.0
const HURT_FLASH := 0.55
const HURT_FLASH_SECONDS := 0.11
const HURT_GRAINS := 26
const HURT_GRAINS_PER_POINT := 14
const HURT_GRAINS_MAX := 130
const HURT_THROW := 420.0
const HURT_LIFT := -120.0
## 浮く数字。
const POP_FONT := 34
const POP_SECONDS := 0.9
const POP_RISE := 34.0
const POP_START := 1.5
const POP_Z := 21
const POP_OUTLINE := 6
## 落ちる砂(ターン終了)。数字は落ちきる少し前に替わる。
const FALL_SECONDS := 0.62
const FALL_NUMBER_AT := 0.40
const RAISE_GRAINS := 16
## 砕け。
const CRUMBLE_SECONDS := 0.46
const CRUMBLE_HOLD := 0.10
const CRUMBLE_GLASS := 22
const CRUMBLE_SAND := 50
const CRUMBLE_TRAIL := 160
const HEAP_WIDTH := 0.5
const HEAP_HEIGHT := 0.17
const HEAP_SINK_SECONDS := 0.36
const CARRY_GRAINS := 80
const CARRY_SECONDS := 0.42
const CARRY_LAG := 0.22
const CARRY_LIFT := 60.0
## 毒砂: 紫に染まって沈む。
const MELT_TINT_SECONDS := 0.24
const MELT_SINK_SECONDS := 0.52
const MELT_GRAINS := 36
const STAIN_SECONDS := 0.7
const POISON_VIOLET := Color(0.64, 0.36, 0.86, 1.0)
const GLASS_SHARDS := 24
## 手札へ還る。
const RECALL_SECONDS := 0.32
const RECALL_GRAINS := 70
const RECALL_SCALE := 0.18
## 反転。
const FLIP_SECONDS := 0.42
const FLIP_OVERSHOOT := 0.05
const FLIP_LIFT := 9.0
const FLIP_RIPPLES := Vector2(118.0, 90.0)
const FLIP_GRAINS := 16
## 数字が渡る弧の高さ(攻撃力は上、体力は下を通る)。
const FLIP_ARCS := Vector2(-26.0, 15.0)
## 相打ちの反撃: 紋章の影が短く突き出す。
const COUNTER_OUT := 0.09
const COUNTER_BACK := 0.16
const COUNTER_REACH := Vector2(46.0, -10.0)
const COUNTER_SIDE := 64.0
const SPARK_RIPPLE := 84.0
const SPARK_GRAINS := 14

## いま器に見せている砂(体力, 攻撃力)。値が変わると、短い時間で新しい量へ移る。
var levels := Vector2.ZERO
## 首を落ちる砂の濃さ。
var flow := 0.0

var _view: CardView
var _goal := Vector2(-1.0, -1.0)
var _pour: Tween
var _fall: Tween
var _rise: Tween
var _lean: Tween
var _flash: Tween
var _flip: Tween
## 演出が引き取った器。枠が空いた後も残る。
var _ghosts: Array[Node] = []


func _init(view: CardView) -> void:
	_view = view


static func weight_for_cost(cost: int) -> int:
	if cost <= LIGHT_MAX_COST:
		return Weight.LIGHT
	if cost >= HEAVY_MIN_COST:
		return Weight.HEAVY
	return Weight.MID


static func land_duration(weight: int) -> float:
	match weight:
		Weight.LIGHT:
			return LIGHT_LAND_DURATION
		Weight.HEAVY:
			return HEAVY_LAND_DURATION
	return LAND_DURATION


## 砂の中から立ち上がっている最中か。
func rising() -> bool:
	return _rise != null and _rise.is_running()


func turning() -> bool:
	return _flip != null and _flip.is_running()


## 見せる砂を `health` と `attack` へ合わせる。`at_once` なら動かさない(駒が入れ替わったとき)。
func pour_to(health: int, attack: int, at_once: bool) -> void:
	var goal := Vector2(health, attack)
	if at_once:
		_kill(_pour)
		_goal = goal
		_set_levels(goal)
		return
	if goal == _goal:
		return
	_goal = goal
	_start_pour(FALL_SECONDS if falling() else HURT_SECONDS)


func falling() -> bool:
	return _fall != null and _fall.is_running()


## 数字を替えるまで待つ秒数。砂が落ちているあいだは、落ちきるのに合わせる。
func number_delay() -> float:
	if not falling():
		return 0.0
	return maxf(FALL_NUMBER_AT - _fall.get_total_elapsed_time(), 0.0)


## 次の対局へ、途中の演出を持ち越さない。
func stop() -> void:
	for tween: Tween in [_pour, _fall, _rise, _lean, _flash, _flip]:
		_kill(tween)
	for ghost in _ghosts:
		if is_instance_valid(ghost):
			ghost.queue_free()
	_ghosts.clear()
	flow = 0.0
	_view.art_layer.rise = 1.0
	_view.art_layer.lift = 0.0
	_view.art_layer.turn = 0.0
	_view.art_layer.flash = 0.0
	_view.art_layer.stretch = Vector2.ONE
	_view.art_layer.pose(Vector2.ZERO, 0.0)
	_view.stats.settle()


# --- 立つ ---------------------------------------------------------------


## 場に出した: 砂を割って器が立ち上がる。`time_rate` は尺の割合(短縮版の演出とそろえる)。
## `wait` 秒のあいだは砂の中に隠れていて、それから立つ(空から落ちてきた物が先に当たる登場)。
func play_land(weight: int, time_rate := 1.0, wait := 0.0) -> void:
	_kill(_rise)
	_view.stats.tuck()
	var seconds := land_duration(weight) * time_rate
	if wait <= 0.0:
		_stand(weight, seconds)
		return
	_set_rise(0.0)
	_rise = _view.create_tween()
	_rise.tween_interval(wait)
	_rise.tween_callback(_stand.bind(weight, seconds))


func _stand(weight: int, seconds: float) -> void:
	beat.emit(Beat.RISE, weight)
	ripple(RISE_RIPPLE, 0.45)
	var how := dust(RISE_GRAINS, Vector2(_tall() * HALF_BODY, 4.0), Vector2(0.0, 30.0))
	if how != null:
		how.spread = Vector2(60.0, 40.0)
		how.life = 0.5
		how.floor_y = foot().y
		var head := foot()
		var tall := _tall() * HEAD
		_view.stage.grains.trail(
			seconds * 0.85,
			func(k: float) -> Vector2: return head - Vector2(0.0, tall * _risen(k * 0.85)),
			how
		)
	_set_rise(0.0)
	_rise = _view.create_tween()
	_rise.tween_method(_set_rise, 0.0, 1.0, seconds)
	_rise.tween_callback(_landed.bind(weight))


func _set_rise(k: float) -> void:
	var up := _risen(k)
	_view.art_layer.rise = up
	_view.feet.layer.queue_redraw()
	_view.feet.grow(clampf(up, 0.0, 1.0))


static func _risen(k: float) -> float:
	return (1.0 - pow(1.0 - k, 3.0)) * (1.0 + RISE_OVERSHOOT * sin(k * PI))


func _landed(weight: int) -> void:
	_view.art_layer.rise = 1.0
	_view.feet.grow(1.0)
	_splash(weight)
	_view.stats.appear()


## 指に付いていた器が、浮いた高さ `lift` からくぼみへ下りる。もう立っているため、砂からは立ち上がらない。
func play_set_down(weight: int, lift: float) -> void:
	_kill(_rise)
	var art := _view.art_layer
	art.rise = 1.0
	_view.feet.grow(1.0)
	_view.stats.settle()
	_rise = _view.create_tween()
	_rise.tween_property(art, "lift", 0.0, set_down_seconds(lift)).from(lift).set_ease(
		Tween.EASE_IN
	)
	_rise.tween_callback(_splash.bind(weight))
	_rise.tween_method(_squash.bind(SET_DOWN_SQUASH[weight]), 0.0, 1.0, SQUASH_SECONDS)


static func set_down_seconds(lift: float) -> float:
	return SET_DOWN_SECONDS * clampf(lift / SET_DOWN_LIFT, 0.0, 1.0)


func _squash(k: float, depth: float) -> void:
	var bend := depth * sin(k * PI) * (1.0 - k)
	_view.art_layer.stretch = Vector2(1.0 + bend, 1.0 - bend)


func _splash(weight: int) -> void:
	beat.emit(Beat.LAND, weight)
	ripple(LAND_RIPPLES[weight], 0.5)
	var how := dust(LAND_GRAINS[weight], Vector2(50.0, 4.0), Vector2(0.0, -60.0))
	if how != null:
		how.spread = Vector2(520.0, 90.0)
		how.life = 0.4
		how.gravity = 700.0
		how.floor_y = foot().y + 6.0
		_view.stage.grains.burst(foot(), how)


# --- 砂が減る・落ちる ------------------------------------------------------


## ダメージ: 上の砂が、当たった向きへガラスの外に噴き出して消える。`dir` は力の向き。
func play_shatter(amount: int, dir := Vector2.UP) -> void:
	beat.emit(Beat.HURT, amount)
	var push := dir.normalized() if dir != Vector2.ZERO else Vector2.UP
	var count := mini(HURT_GRAINS + HURT_GRAINS_PER_POINT * amount, HURT_GRAINS_MAX)
	var how := sand(count, Vector2(16.0, 14.0), push * HURT_THROW + Vector2(0.0, HURT_LIFT))
	if how != null:
		how.spread = Vector2(330.0, 300.0)
		how.life = 0.5
		how.gravity = 700.0
		how.size = 3.6
		_view.stage.grains.burst(room(UPPER_ROOM), how)
	if amount > 0:
		pop("-%d" % amount, SandPalette.today().text)
	flash()
	_view.stats.catch_up()
	if _view.striking or not _view.stands():
		return
	_kill(_lean)
	_lean = _view.create_tween()
	_lean.tween_method(_set_lean.bind(push), 0.0, 1.0, HURT_SECONDS)


func flash() -> void:
	_kill(_flash)
	_flash = _view.create_tween()
	_flash.tween_property(_view.art_layer, "flash", 0.0, HURT_FLASH_SECONDS).from(HURT_FLASH)


func _set_lean(k: float, push: Vector2) -> void:
	var bend := sin(k * PI)
	_view.art_layer.pose(push * HURT_PUSH * bend, push.x * HURT_LEAN * bend)


## ターン終了の1粒: 上の部屋から下の部屋へ、首を一筋が通る。
func play_drop() -> void:
	_kill(_fall)
	_fall = _view.create_tween()
	_fall.tween_method(_set_flow, 0.0, 1.0, FALL_SECONDS)
	if _pour != null and _pour.is_running():
		_start_pour(FALL_SECONDS)
	_view.stats.catch_up()


## 効果で砂が上へ戻る(`play_drop()` の逆向き)。
func play_raise() -> void:
	_view.stats.catch_up()
	var how := sand(RAISE_GRAINS, Vector2(8.0, 6.0), Vector2.ZERO)
	if how == null:
		return
	how.life = 0.34
	how.size = 2.6
	_view.stage.grains.stream(room(LOWER_ROOM), room(UPPER_ROOM), Vector2(8.0, 5.0), 0.0, 0.2, how)


func _set_flow(k: float) -> void:
	flow = 1.0 if k > 0.02 and k < 0.96 else 0.0
	_view.art_layer.pour()


func _start_pour(seconds: float) -> void:
	_kill(_pour)
	if not _view.is_inside_tree():
		_set_levels(_goal)
		return
	_pour = _view.create_tween()
	if seconds != FALL_SECONDS:
		_pour.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_pour.tween_method(_set_levels, levels, _goal, seconds)


func _set_levels(value: Vector2) -> void:
	levels = value
	_view.art_layer.pour()


# --- いなくなる -----------------------------------------------------------


## 破壊: 器が上から砂に崩れ、その場に小山を作ってから、墓地の字へ流れていく。
func play_break(card: CardData) -> void:
	beat.emit(Beat.CRUMBLE, 0)
	var ghost := _take()
	var stage := _view.stage
	if stage != null:
		_shed_glass()
		_shed_sand(card)
		_heap_up(card)
	if ghost == null:
		return
	var tween := ghost.create_tween()
	tween.tween_property(ghost, "crumble", 1.0, CRUMBLE_SECONDS).from(0.001)
	tween.parallel().tween_method(_empty_feet, 1.0, 0.0, CRUMBLE_SECONDS)
	tween.tween_callback(ghost.queue_free)


func _shed_glass() -> void:
	var tone := SandPalette.select
	var shards := SandGrains.spray(
		CRUMBLE_GLASS, [tone.lightened(0.7), tone.lightened(0.3)], Vector2(20, 26), Vector2(0, -90)
	)
	shards.spread = Vector2(520.0, 380.0)
	shards.life = 0.45
	shards.gravity = 1100.0
	shards.size = 4.5
	_view.stage.grains.burst(room(UPPER_ROOM), shards)


func _shed_sand(card: CardData) -> void:
	var at := foot()
	var colors := sand_colors(card)
	var spill := SandGrains.spray(CRUMBLE_SAND, colors, Vector2(24, 40), Vector2(0, -40))
	spill.spread = Vector2(260.0, 200.0)
	spill.life = 0.7
	spill.size = 3.6
	spill.floor_y = at.y
	_view.stage.grains.burst(room(LOWER_ROOM), spill)
	var tall := _tall()
	var fall := SandGrains.spray(
		CRUMBLE_TRAIL,
		_view.ground.dust + colors,
		Vector2(tall * HALF_BODY, 6.0),
		Vector2(0.0, 60.0)
	)
	fall.spread = Vector2(70.0, 60.0)
	fall.life = 0.55
	fall.size = 3.4
	fall.floor_y = at.y
	_view.stage.grains.trail(
		CRUMBLE_SECONDS,
		func(k: float) -> Vector2: return at - Vector2(0.0, tall * HEAD * (1.0 - k)),
		fall
	)


func _heap_up(card: CardData) -> void:
	var stage := _view.stage
	var ground := _view.ground
	var tall := _tall()
	var at := foot() + Vector2(4.0, 0.0)
	var heap := stage.traces.heap(ground, at, tall * HEAP_WIDTH, tall * HEAP_HEIGHT)
	var tween := heap.create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(heap, "rise", 1.0, CRUMBLE_SECONDS)
	tween.tween_interval(CRUMBLE_HOLD)
	var colors: Array = ground.dust + sand_colors(card)
	tween.tween_callback(
		func() -> void:
			var how := SandGrains.spray(
				CARRY_GRAINS, colors, Vector2(tall * 0.34, 7.0), Vector2.ZERO
			)
			how.life = CARRY_SECONDS
			var goal := stage.grave_of(ground)
			stage.grains.stream(
				at - Vector2(0.0, 6.0), goal, Vector2(14.0, 4.0), CARRY_LIFT, CARRY_LAG, how
			)
	)
	tween.tween_property(heap, "rise", 0.0, HEAP_SINK_SECONDS)
	tween.tween_callback(heap.queue_free)


## 毒砂で倒れた: 崩れずに上から紫に染まり、そのまま砂の中へ沈む。染みがしばらく残る。
func play_melt(_card: CardData) -> void:
	beat.emit(Beat.MELT, 0)
	_stain()
	var ghost := _take()
	if ghost == null:
		return
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.show_behind_parent = true
	clip.position = Vector2(-CardArtLayer.PAD, -CardArtLayer.PAD)
	clip.size = Vector2(
		_view.size.x + CardArtLayer.PAD * 2.0,
		CardView.FOOT_Y + CardArtLayer.PAD + CardArtLayer.CLIP_BELOW
	)
	_view.add_child(clip)
	_view.move_child(clip, ghost.get_index())
	_ghosts.append(clip)
	ghost.reparent(clip, false)
	ghost.position -= clip.position
	var tween := clip.create_tween()
	tween.tween_property(ghost, "modulate", POISON_VIOLET, MELT_TINT_SECONDS)
	(
		tween
		. tween_property(
			ghost, "position:y", ghost.position.y + CardView.BOARD_ART_SIDE, MELT_SINK_SECONDS
		)
		. set_trans(Tween.TRANS_SINE)
		. set_ease(Tween.EASE_IN)
	)
	tween.parallel().tween_method(_empty_feet, 1.0, 0.0, MELT_SINK_SECONDS)
	tween.tween_callback(clip.queue_free)


func _stain() -> void:
	var stain := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			UiKit.glow(
				shape.get_canvas_item(),
				Vector2.ZERO,
				CardView.HOLLOW_RADIUS * 1.5,
				Color(POISON_VIOLET.darkened(0.35), 0.9)
			)
	)
	stain.position = Vector2(_view.size.x * 0.5, CardView.FOOT_Y)
	stain.show_behind_parent = true
	stain.modulate.a = 0.0
	_view.add_child(stain)
	_view.move_child(stain, 0)
	_ghosts.append(stain)
	var tween := stain.create_tween()
	tween.tween_property(stain, "modulate:a", 1.0, MELT_TINT_SECONDS)
	tween.tween_interval(MELT_SINK_SECONDS)
	tween.tween_property(stain, "modulate:a", 0.0, STAIN_SECONDS)
	tween.tween_callback(stain.queue_free)
	if _view.stage == null:
		return
	var tones := [POISON_VIOLET, POISON_VIOLET.darkened(0.3)]
	var bubbles := SandGrains.spray(MELT_GRAINS, tones, Vector2(44.0, 6.0), Vector2(0.0, -90.0))
	bubbles.spread = Vector2(60.0, 60.0)
	bubbles.gravity = 140.0
	bubbles.life = 0.6
	bubbles.size = 4.2
	var at := foot()
	_view.stage.grains.trail(MELT_SINK_SECONDS, func(_k: float) -> Vector2: return at, bubbles)


## 硝子が最初のダメージを吸った: 膜だけが割れて散る。
func play_glass_break() -> void:
	beat.emit(Beat.FILM, 0)
	flash()
	if _view.shown != null:
		_view.shown.glass_intact = false
		_view.queue_redraw()
	if _view.stage == null:
		return
	var tone := SandPalette.select
	var shards := SandGrains.spray(
		GLASS_SHARDS,
		[Color.WHITE, tone.lightened(0.5), tone],
		Vector2(_tall() * HALF_BODY, _tall() * 0.36),
		Vector2(0.0, -60.0)
	)
	shards.spread = Vector2(420.0, 300.0)
	shards.life = 0.5
	shards.size = 5.0
	_view.stage.grains.burst(room(0.5), shards)
	_view.stage.traces.tinted_ripple(foot(), 110.0, tone.lightened(0.5), tone, 0.4, false)


## 砂へ還す: 器が縮みながら浮き、砂の筋になって手札へ戻る。`toward` は画面の上の位置。
func play_recall(card: CardData, toward: Vector2) -> void:
	beat.emit(Beat.RECALL, 0)
	var ghost := _take()
	if _view.stage != null:
		var how := SandGrains.spray(
			RECALL_GRAINS,
			sand_colors(card),
			Vector2(_tall() * HALF_BODY, _tall() * 0.3),
			Vector2.ZERO
		)
		how.life = 0.40
		how.delay = RECALL_SECONDS * 0.4
		_view.stage.grains.stream(room(0.55), toward, Vector2(30.0, 14.0), 50.0, 0.16, how)
	ripple(RISE_RIPPLE, 0.4, true)
	if ghost == null:
		return
	var tween := ghost.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tween.tween_property(ghost, "scale", ghost.scale * RECALL_SCALE, RECALL_SECONDS)
	tween.parallel().tween_property(
		ghost, "position:y", ghost.position.y - CardView.BOARD_ART_SIDE * 0.5, RECALL_SECONDS
	)
	tween.parallel().tween_property(ghost, "modulate:a", 0.0, RECALL_SECONDS)
	tween.parallel().tween_method(_empty_feet, 1.0, 0.0, RECALL_SECONDS)
	tween.tween_callback(ghost.queue_free)


## 器を引き取り、枠からは消えたことにする。器の形が無いカードは null。
func _take() -> HourglassVessel:
	var ghost := _view.art_layer.release()
	_view.leave()
	if ghost == null:
		_empty_feet(0.0)
		return null
	ghost.show_behind_parent = true
	_view.add_child(ghost)
	_view.move_child(ghost, _view.art_layer.get_index() + 1)
	_ghosts = _ghosts.filter(is_instance_valid)
	_ghosts.append(ghost)
	return ghost


## 器がいなくなった足元の砂を平らへ戻す。同じ枠に次の駒が出ていれば触らない。
func _empty_feet(left: float) -> void:
	if not _view.stands():
		_view.feet.grow(left)


# --- 反転・合図 -----------------------------------------------------------


## 反転: 器は立ったまま、ガラスだけが半回転する。2つの数字は足元で入れ替わる。
func play_flip() -> void:
	_kill(_flip)
	beat.emit(Beat.FLIP, 0)
	ripple(FLIP_RIPPLES.x, 0.7)
	_flip = _view.create_tween()
	_flip.tween_method(_set_turn, 0.0, 1.0, FLIP_SECONDS)
	_flip.tween_callback(finish_flip)


func _set_turn(k: float) -> void:
	var eased := smoothstep(0.0, 1.0, k)
	var turned := eased + FLIP_OVERSHOOT * sin(eased * PI) * eased
	_view.art_layer.turn = PI * turned
	_view.art_layer.lift = FLIP_LIFT * sin(k * PI)
	_view.stats.carry(eased, FLIP_ARCS)


## 回りきった。ガラスを立て直し、値を反転後のものへ替える。
## 上下の砂も同じコマで入れ替える(返りきったガラスと同じ見た目のまま、角度だけを0へ戻すため)。
func finish_flip() -> void:
	_view.art_layer.turn = 0.0
	if _view.stats.held:
		pour_to(roundi(_goal.y), roundi(_goal.x), true)
	_view.art_layer.lift = 0.0
	_view.stats.carry(0.0, FLIP_ARCS)
	_view.stats.release()
	beat.emit(Beat.FLIPPED, 0)
	ripple(FLIP_RIPPLES.y, 0.35)
	var how := dust(FLIP_GRAINS, Vector2(40.0, 3.0), Vector2(0.0, -30.0))
	if how == null:
		return
	how.spread = Vector2(260.0, 60.0)
	how.life = 0.35
	how.gravity = 700.0
	how.floor_y = foot().y + 5.0
	_view.stage.grains.burst(foot(), how)


## 相打ちの反撃: 紋章の影が砂で攻撃側へ短く突き出す。`dir_x` は正で右。
func play_counter(dir_x: float) -> void:
	if _view.card == null or _view.card.emblem == null:
		return
	var shadow := shadow_of(_view.card, COUNTER_SIDE)
	shadow.z_index = POP_Z
	shadow.position = Vector2(_view.size.x * 0.5, CardView.FOOT_Y - CardView.BOARD_ART_SIDE * 0.45)
	_view.add_child(shadow)
	_ghosts.append(shadow)
	var reach := Vector2(dir_x * COUNTER_REACH.x, COUNTER_REACH.y)
	var home := shadow.position
	var full := shadow.scale
	shadow.scale = full * 0.5
	var tween := shadow.create_tween()
	tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(shadow, "position", home + reach, COUNTER_OUT)
	tween.parallel().tween_property(shadow, "scale", full, COUNTER_OUT)
	tween.tween_property(shadow, "position", home + reach * 0.6, COUNTER_BACK)
	tween.parallel().tween_property(shadow, "modulate:a", 0.0, COUNTER_BACK)
	tween.tween_callback(shadow.queue_free)


## 効果が働いた駒の合図: 足元に波紋が1つ広がり、砂が小さく舞う。
func play_spark() -> void:
	ripple(SPARK_RIPPLE, 0.45)
	var how := dust(SPARK_GRAINS, Vector2(34.0, 3.0), Vector2(0.0, -150.0))
	if how == null:
		return
	how.spread = Vector2(120.0, 70.0)
	how.life = 0.4
	how.gravity = 700.0
	how.floor_y = foot().y + 4.0
	_view.stage.grains.burst(foot(), how)


## カード固有の紋章を、砂の色の影にしたもの。
static func shadow_of(card: CardData, side: float) -> Sprite2D:
	var shadow := Sprite2D.new()
	shadow.texture = card.emblem
	shadow.scale = Vector2.ONE * side / maxf(card.emblem.get_size().y, 1.0)
	shadow.modulate = SandPalette.of(HourglassForms.sand_color(card.art_key())).sand_hi.lightened(
		0.35
	)
	return shadow


## 駒の上に浮く数字。
func pop(text: String, color: Color) -> void:
	var label := PaintedShape.new(
		func(shape: PaintedShape) -> void:
			var font := TextGlyphs.ui_font()
			var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, POP_FONT).x
			var at := Vector2(-width * 0.5, POP_FONT * 0.36)
			var ink := SandPalette.today().plate_low
			shape.draw_string_outline(
				font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, POP_FONT, POP_OUTLINE, ink
			)
			shape.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, POP_FONT, color)
	)
	label.z_index = POP_Z
	label.position = Vector2(
		_view.size.x * 0.5, CardView.FOOT_Y - CardView.BOARD_ART_SIDE * UPPER_ROOM - 30.0
	)
	label.scale = Vector2.ONE * POP_START
	_view.add_child(label)
	_ghosts.append(label)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, POP_SECONDS / 7.0)
	(
		tween
		. parallel()
		. tween_property(label, "position:y", label.position.y - POP_RISE, POP_SECONDS)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_CUBIC)
	)
	tween.parallel().tween_property(label, "modulate:a", 0.0, POP_SECONDS * 0.4).set_delay(
		POP_SECONDS * 0.6
	)
	tween.tween_callback(label.queue_free)


# --- 道具 ---------------------------------------------------------------


## 足元の画面の上の位置。
func foot() -> Vector2:
	return _view.on_screen(Vector2(_view.size.x * 0.5, CardView.FOOT_Y))


## 器の高さ `ratio` の所の、画面の上の位置。
func room(ratio: float) -> Vector2:
	return foot() - Vector2(0.0, _tall() * ratio)


func ripple(radius: float, seconds: float, inward := false) -> void:
	if _view.stage != null:
		_view.stage.traces.ripple(_view.ground, foot(), radius * _view.base_scale, seconds, inward)


## 足元の砂の色の粒。道具が無ければ null。
func dust(count: int, area: Vector2, velocity: Vector2) -> SandGrains.Spray:
	if _view.stage == null:
		return null
	return SandGrains.spray(count, _view.ground.dust, area * _view.base_scale, velocity)


## 駒の砂の色の粒。道具が無ければ null。
func sand(count: int, area: Vector2, velocity: Vector2) -> SandGrains.Spray:
	if _view.stage == null or _view.card == null:
		return null
	return SandGrains.spray(count, sand_colors(_view.card), area * _view.base_scale, velocity)


static func sand_colors(card: CardData) -> Array:
	var color := HourglassForms.sand_color(card.art_key())
	return [color, color.lightened(0.3), color.darkened(0.15)]


## 画面の上の器の高さ。
func _tall() -> float:
	return CardView.BOARD_ART_SIDE * _view.base_scale


static func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()
