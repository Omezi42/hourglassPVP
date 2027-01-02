class_name DeckDune
extends Control
## デッキの中身が、砂丘の尾根にコスト順に立つ(GameDesign.md 9章「デッキ一覧」)。種類ごとに1つ、砂術は立てない。
## 縦は2つの尾根に分ける。器に触れると、脇に読む札が立つ。

const POSE := "decks"
const AREA := Rect2(0.0, 216.0, 1280.0, 236.0)
const PORTRAIT_AREA := Rect2(0.0, 300.0, 720.0, 410.0)
## 器の列の左右の端(足元の中心)。
const SPAN := Vector2(74.0, 1206.0)
const PORTRAIT_SPAN := Vector2(58.0, 662.0)
const STEP := 80.0
const PORTRAIT_STEP := 88.0
const TALL := 100.0
const PORTRAIT_TALL := 112.0
## 種類が多いとき、間隔に合わせて器を縮める割合。
const TALL_PER_STEP := 1.34
## 入れ替わり。左から順に沈み、続けて次が立つ(合わせて0.3秒以内)。
const WAVE_SECONDS := 0.12
const SINK_SECONDS := 0.08
const RISE_SECONDS := 0.17
const SWAP_SECONDS := WAVE_SECONDS + RISE_SECONDS

## お試しの中身を見せる(持っていないカードも埋もれさせない)。
var lent := false
var _view: SandView
## 立つ地形の姿と、縦でそのぶん下げる量(みんなのデッキの1件)。
var _pose := POSE
var _portrait_drop := 0.0
var _reader: CardReader
var _portrait := false
var _stands: Array[DeckStand] = []
var _old: Array[DeckStand] = []
var _aimed: DeckStand
var _swap: Tween


func _init(view: SandView, reader: CardReader, pose := POSE, portrait_drop := 0.0) -> void:
	_view = view
	_reader = reader
	_pose = pose
	_portrait_drop = portrait_drop
	mouse_exited.connect(_aim.bind(null))


## `cards` を立てる。持っている枚数より多く入っているカードは埋もれる。
func show_deck(cards: Array, moving: bool) -> void:
	_finish()
	_aim(null)
	_old = _stands
	_stands = []
	var last_cost := -1
	for card in kinds_of(cards):
		var lacking := not lent and cards.count(card) > AccountService.usable_copies(card)
		_stands.append(DeckStand.new(card, card.cost != last_cost, lacking))
		last_cost = card.cost
	_line_up()
	if not moving:
		_step(SWAP_SECONDS)
		_finish()
		return
	_step(0.0)
	_swap = create_tween()
	_swap.tween_method(_step, 0.0, SWAP_SECONDS, SWAP_SECONDS)
	_swap.tween_callback(_clear_old)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	var area := PORTRAIT_AREA if portrait else AREA
	position = area.position + Vector2(0.0, _portrait_drop if portrait else 0.0)
	size = area.size
	_finish()
	_line_up()


## `card` の器が見えている範囲(画面の上)。
func body_of(card: CardData) -> Rect2:
	for stand in _stands:
		if stand.card == card:
			return stand.body()
	return Rect2()


## デッキの砂時計を、種類ごとに1つ、コスト順に。
static func kinds_of(cards: Array) -> Array[CardData]:
	var kinds: Array[CardData] = []
	for card: CardData in cards:
		if not card.is_spell and not kinds.has(card):
			kinds.append(card)
	kinds.sort_custom(CardLibrary.compare_by_cost)
	return kinds


func _line_up() -> void:
	var rows := 2 if _portrait else 1
	var per_row := ceili(_stands.size() / float(rows))
	var span := PORTRAIT_SPAN if _portrait else SPAN
	var step := PORTRAIT_STEP if _portrait else STEP
	step = minf(step, (span.y - span.x) / maxi(per_row - 1, 1))
	var tall := minf(PORTRAIT_TALL if _portrait else TALL, step * TALL_PER_STEP)
	for i in _stands.size():
		var row := i / maxi(per_row, 1)
		var in_row := mini(per_row, _stands.size() - row * per_row)
		var x := (span.x + span.y) * 0.5 + (i % per_row - (in_row - 1) * 0.5) * step
		var layer := _view.middle if row == 0 else _view.standing(row - 1)
		if _stands[i].get_parent() == null:
			layer.add_child(_stands[i])
		elif _stands[i].get_parent() != layer:
			_stands[i].reparent(layer, false)
		_stands[i].settle(Vector2(x, SandLand.front_of(_pose, row).crest_at(x)), tall)


func _step(gone: float) -> void:
	for i in _old.size():
		var start := WAVE_SECONDS * i / maxi(_old.size() - 1, 1)
		_old[i].rise(1.0 - clampf((gone - start) / SINK_SECONDS, 0.0, 1.0))
	for i in _stands.size():
		var start := WAVE_SECONDS * i / maxi(_stands.size() - 1, 1)
		_stands[i].rise(ease(clampf((gone - start) / RISE_SECONDS, 0.0, 1.0), 0.4))


func _finish() -> void:
	if _swap != null and _swap.is_valid():
		_swap.kill()
		_step(SWAP_SECONDS)
	_swap = null
	_clear_old()


func _clear_old() -> void:
	for stand in _old:
		stand.queue_free()
	_old = []


func _gui_input(event: InputEvent) -> void:
	var mouse := event as InputEventMouse
	if mouse == null:
		return
	var button := event as InputEventMouseButton
	var lifted := button != null and not button.pressed
	if lifted and event.device == InputEvent.DEVICE_ID_EMULATION:
		_aim(null)
		return
	_aim(_stand_at(mouse.position + position))


func _stand_at(at: Vector2) -> DeckStand:
	var nearest: DeckStand = null
	for stand in _stands:
		var body := stand.body()
		if not body.has_point(at):
			continue
		if nearest == null or absf(at.x - stand.spot.x) < absf(at.x - nearest.spot.x):
			nearest = stand
	return nearest


func _aim(stand: DeckStand) -> void:
	if stand == _aimed:
		return
	if _aimed != null and is_instance_valid(_aimed):
		_aimed.hover(false)
	_aimed = stand
	if stand == null:
		_reader.leave()
		return
	stand.hover(true)
	_reader.show_card(stand.card, stand.body())
