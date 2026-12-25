class_name DeckCarry
extends Control
## 一覧から札を持ち上げて砂丘へ運ぶ(GameDesign.md 9章「デッキ編集」)。運んでいる札は砂丘の上で器になり、
## 一覧の側へ戻すと札に戻る。デッキの中身は変えず、入った・出た・離したを画面へ知らせる。
##
## 押した札が離すまで指の相手であり続けるので、動きはその札の `gui_input` から受ける。

signal entered(card: CardData)
signal exited(card: CardData)
## 砂丘の上で離した。`from` は持っていた器の範囲(画面の上)。
signal dropped(card: CardData, from: Rect2)

## 指へ付いてくる速さ・大きさと傾きの変わる速さ・ほどける速さ。
const FOLLOW := 34.0
const GROW := 16.0
const MELT_SPEED := 9.0
## 運ぶ速さ(1秒あたりの画素)に対する傾きと、その上限。
const TILT := 0.00011
const TILT_MAX := 0.16
const BACK_SECONDS := 0.18
## 持ち上げた札の、一覧に残る跡の濃さ。
const GONE := 0.4
## 器を持つ所(足元から。器の高さに対する比)。
const GRIP := 0.45
## 持っている器の、立っている器に対する大きさ(紛れないように)。
const HELD := 1.4
const GRAINS := 26
const GRAIN_AREA := Vector2(34.0, 46.0)
const GRAIN_PUSH := Vector2(0.0, 40.0)
const GRAIN_SPREAD := Vector2(120.0, 90.0)

var _bed: DeckBed
var _tile: CardTile
var _hand: HandCard
## 砂術がほどけたあとの、砂に立つ印。
var _seal: PaintedShape
var _at := Vector2.ZERO
var _moved := 0.0
var _inside := false
var _grains := SandGrains.new()


func _init(bed: DeckBed) -> void:
	_bed = bed
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	anchor_right = 1.0
	anchor_bottom = 1.0
	add_child(_grains)
	visibility_changed.connect(_on_visibility_changed)


## `_init` で切っても、準備ができたときにエンジンが有効へ戻す。
func _ready() -> void:
	set_process(false)


func is_carrying() -> bool:
	return _hand != null


## `at` は指の位置(画面の上)。
func lift(tile: CardTile, at: Vector2) -> void:
	if is_carrying():
		return
	_tile = tile
	_at = at
	_moved = 0.0
	_inside = false
	tile.take_up()
	tile.modulate.a = GONE
	tile.gui_input.connect(_on_input)
	_hand = HandCard.new(tile.card)
	_hand.unit = tile.unit
	_hand.position = _rest_at(tile)
	add_child(_hand)
	if tile.card.is_spell:
		_seal = PaintedShape.new(_paint_seal)
		add_child(_seal)
	move_child(_grains, -1)
	_lay()
	set_process(true)


## 運ぶのをやめて、その場で片づける。
func cancel() -> void:
	if not is_carrying():
		return
	var hand := _hand
	var tile := _put_down()
	hand.queue_free()
	tile.modulate.a = 1.0
	if _inside:
		_inside = false
		exited.emit(hand.card_data())


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		cancel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()


func _on_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion != null:
		_at = _tile.get_global_transform() * motion.position
		_moved += motion.relative.x
		_cross(_bed.get_global_rect().has_point(_at))
	var button := event as InputEventMouseButton
	if button != null and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_let_go()


## 砂丘の内と外をまたいだ。
func _cross(inside: bool) -> void:
	if inside == _inside:
		return
	_inside = inside
	if inside:
		_burst()
		entered.emit(_hand.card_data())
	else:
		exited.emit(_hand.card_data())


func _burst() -> void:
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid, palette.accent]
	var spray := SandGrains.spray(GRAINS, colors, GRAIN_AREA, GRAIN_PUSH)
	spray.spread = GRAIN_SPREAD
	_grains.burst(_hand.position, spray)


func _let_go() -> void:
	var hand := _hand
	var from := _vessel_rect()
	var tile := _put_down()
	if _inside:
		_inside = false
		hand.queue_free()
		create_tween().tween_property(tile, "modulate:a", 1.0, BACK_SECONDS)
		dropped.emit(hand.card_data(), from)
	else:
		_go_back(hand, tile)


## 指を離した。運んでいた札を手放して、一覧の札を返す。
func _put_down() -> CardTile:
	var tile := _tile
	tile.gui_input.disconnect(_on_input)
	tile.let_down()
	_tile = null
	_hand = null
	if _seal != null:
		_seal.queue_free()
		_seal = null
	set_process(false)
	return tile


## 一覧の元の札へ戻る。
func _go_back(hand: HandCard, tile: CardTile) -> void:
	var at := hand.position
	var unit := hand.unit
	var melt := hand.melt
	var tilt := hand.rotation
	var step := func(gone: float) -> void:
		hand.position = at.lerp(_rest_at(tile), gone)
		hand.unit = lerpf(unit, tile.unit, gone)
		hand.melt = melt * (1.0 - gone)
		hand.rotation = tilt * (1.0 - gone)
		hand.lay()
		hand._stand.visible = false
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(step, 0.0, 1.0, BACK_SECONDS)
	tween.tween_callback(hand.queue_free)
	tween.tween_callback(tile.set_modulate.bind(Color.WHITE))


static func _rest_at(tile: CardTile) -> Vector2:
	return tile.get_global_rect().get_center()


func _tall() -> float:
	return _bed.tall_of(_tile.card) * HELD


func _vessel_rect() -> Rect2:
	var tall := _tall()
	var wide := tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	var foot := _hand.position + Vector2(0.0, tall * GRIP)
	return Rect2(foot - Vector2(wide * 0.5, tall), Vector2(wide, tall))


func _process(delta: float) -> void:
	var turned := 1.0 - exp(-GROW * delta)
	var tilt := clampf(_moved / maxf(delta, 0.001) * TILT, -TILT_MAX, TILT_MAX)
	_moved = 0.0
	_hand.position = _hand.position.lerp(_at, 1.0 - exp(-FOLLOW * delta))
	_hand.rotation = lerpf(_hand.rotation, tilt, turned)
	_hand.unit = lerpf(_hand.unit, _tile.unit * CardTile.LIFTED, turned)
	_hand.melt = move_toward(_hand.melt, float(_inside), MELT_SPEED * delta)
	_lay()


func _lay() -> void:
	var tall := _tall()
	_hand.foot = _hand.position + Vector2(0.0, tall * GRIP)
	_hand.stand_height = tall
	_hand.lay()
	# 場の駒の数字は、砂丘に立つ器の大きさには合わない。
	_hand._stand.visible = false
	if _seal != null:
		_seal.position = _hand.foot
		_seal.modulate.a = _hand.melt


func _paint_seal(canvas: PaintedShape) -> void:
	if _tile != null:
		SandMarks.likeness(canvas, Vector2.ZERO, _tall(), _tile.card)
