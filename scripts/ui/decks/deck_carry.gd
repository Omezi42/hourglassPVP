class_name DeckCarry
extends Control
## 一覧の札と砂丘の器を、持ち上げて運ぶ(GameDesign.md 9章「デッキ編集」)。運んでいるものは砂丘の上で器になり、
## 一覧の側では札になる。デッキの中身は変えず、入った・出た・離したを画面へ知らせる。
##
## 引き抜いた器は運んでいる間に片づくことがあるので、動きは押した物からではなく `_input()` で受ける。

signal entered(card: CardData)
signal exited(card: CardData)
## 一覧の札を、砂丘の上で離した。`from` は持っていた器の範囲(画面の上)。
signal dropped(card: CardData, from: Rect2)
## 引き抜いた器を、砂丘の上で離した。運ぶのをやめたときは `from` に面積が無い。
signal put_back(card: CardData, from: Rect2)
## 引き抜いた器を、一覧の側で離した。
signal taken(card: CardData)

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
## 引き抜いた足元から、左右へ出る砂。
const ROOT_GRAINS := 12
const ROOT_AREA := Vector2(16.0, 3.0)
const ROOT_PUSH := Vector2(70.0, -150.0)
const ROOT_SPREAD := Vector2(90.0, 80.0)
const ROOT_SIZE := 3.0
const ROOT_SIDE := 0.12
const ROOT_FLOOR := 6.0

var _bed: DeckBed
var _wall: CardWall
## 持ち上げた一覧の札。砂丘の器を引き抜いたときは null。
var _tile: CardTile
var _hand: HandCard
## 砂術がほどけたあとの、砂に立つ印。
var _seal: PaintedShape
var _at := Vector2.ZERO
var _moved := 0.0
var _inside := false
## 持っている器の、立っている器に対する大きさ。
var _held := HELD
var _grains := SandGrains.new()


func _init(bed: DeckBed, wall: CardWall) -> void:
	_bed = bed
	_wall = wall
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


## 一覧の札を持ち上げる。`at` は指の位置(画面の上)。
func lift(tile: CardTile, at: Vector2) -> void:
	if is_carrying():
		return
	_tile = tile
	tile.take_up()
	tile.modulate.a = GONE
	_inside = false
	_held = HELD
	_take(tile.card, _rest_at(tile), at)


## 砂丘の器を引き抜く。
func pull(piece: DeckPiece, at: Vector2) -> void:
	if is_carrying():
		return
	piece.take_up()
	_inside = true
	_held = 1.0
	var foot := piece.global_position + piece.foot()
	_take(piece.card, foot - Vector2(0.0, piece.tall() * GRIP), at)
	_kick(foot, piece.tall())


func _take(card: CardData, from: Vector2, at: Vector2) -> void:
	_at = at
	_moved = 0.0
	_hand = HandCard.new(card)
	_hand.unit = _wall.unit()
	_hand.melt = float(_inside)
	_hand.position = from
	add_child(_hand)
	if card.is_spell:
		_seal = PaintedShape.new(_paint_seal)
		add_child(_seal)
	move_child(_grains, -1)
	_lay()
	set_process(true)


## 運ぶのをやめて、その場で片づける。
func cancel() -> void:
	if not is_carrying():
		return
	var card := _hand.card_data()
	_hand.queue_free()
	var tile := _put_down()
	if tile != null:
		tile.modulate.a = 1.0
	if _inside:
		exited.emit(card)
	if tile == null:
		put_back.emit(card, Rect2())


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		cancel()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		cancel()


func _input(event: InputEvent) -> void:
	if not is_carrying():
		return
	var motion := event as InputEventMouseMotion
	if motion != null:
		_at = motion.position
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


## 引き抜いた足元から、砂がこぼれる。
func _kick(foot: Vector2, tall: float) -> void:
	var palette := SandPalette.today()
	for way: float in [-1.0, 1.0]:
		var push := ROOT_PUSH * Vector2(way, 1.0)
		var colors := [palette.sand_hi, palette.sand_mid]
		var spray := SandGrains.spray(ROOT_GRAINS, colors, ROOT_AREA, push)
		spray.spread = ROOT_SPREAD
		spray.size = ROOT_SIZE
		spray.floor_y = foot.y + ROOT_FLOOR
		_grains.burst(foot + Vector2(way * tall * ROOT_SIDE, -2.0), spray)


func _let_go() -> void:
	var hand := _hand
	var card := hand.card_data()
	var from := _vessel_rect()
	var tile := _put_down()
	if _inside:
		hand.queue_free()
		if tile == null:
			put_back.emit(card, from)
			return
		create_tween().tween_property(tile, "modulate:a", 1.0, BACK_SECONDS)
		dropped.emit(card, from)
		return
	if tile == null:
		taken.emit(card)
		tile = _wall.tile_of(card)
	if tile != null:
		_go_back(hand, tile)
	else:
		_fade(hand)


## 指を離した。運んでいたものを手放して、持ち上げた一覧の札を返す。
func _put_down() -> CardTile:
	var tile := _tile
	if tile != null:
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


## 帰る札が一覧に見えていない(絞り込み・送った先)。
func _fade(hand: HandCard) -> void:
	var tween := create_tween()
	tween.tween_property(hand, "modulate:a", 0.0, BACK_SECONDS)
	tween.tween_callback(hand.queue_free)


static func _rest_at(tile: CardTile) -> Vector2:
	return tile.get_global_rect().get_center()


func _tall() -> float:
	return _bed.tall_of(_hand.card_data()) * _held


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
	_hand.unit = lerpf(_hand.unit, _wall.unit() * CardTile.LIFTED, turned)
	_held = lerpf(_held, HELD, turned)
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
		_seal.scale = Vector2.ONE * _held / HELD
		_seal.modulate.a = _hand.melt


func _paint_seal(canvas: PaintedShape) -> void:
	if _hand != null:
		var card := _hand.card_data()
		SandMarks.likeness(canvas, Vector2.ZERO, _bed.tall_of(card) * HELD, card)
