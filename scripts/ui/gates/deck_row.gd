class_name DeckRow
extends Control
## 砂の上に並べた、使うデッキ(GameDesign.md 9章「対局の種類を選ぶ画面」・27章「画面」)。名前・「替える」・デッキの砂時計をコスト順に。

signal change_pressed

const LABEL := "使うデッキ"
const CHANGE := "替える"
## 1つも保存していないときに使うデッキの名前。
const FIRST_DECK := "基本"
const TOP := 608.0
const PORTRAIT_TOP := 1122.0
const LABEL_AT := Vector2(52.0, 38.0)
const NAME_AT := Vector2(52.0, 68.0)
const LABEL_PX := 14
const NAME_PX := 24
const NAME_ROOM := 172.0
const CHANGE_AT := Vector2(240.0, 67.0)
const CHANGE_PX := 17
const PORTRAIT_LABEL_AT := Vector2(28.0, 40.0)
const PORTRAIT_NAME_AT := Vector2(150.0, 40.0)
const PORTRAIT_LABEL_PX := 21
const PORTRAIT_NAME_PX := 28
const PORTRAIT_NAME_ROOM := 440.0
const PORTRAIT_CHANGE_AT := Vector2(692.0, 40.0)
const PORTRAIT_CHANGE_PX := 24
const PORTRAIT_CHANGE_REACH := Vector2(28.0, 24.0)
## 器の並び(左端の器の中央・右端・足元の高さ)と、間・高さ。
const ROW := Vector3(350.0, 1236.0, 90.0)
const PORTRAIT_ROW := Vector3(62.0, 664.0, 138.0)
const STEP := 64.0
const PORTRAIT_STEP := 66.0
const TALL := 72.0
const PORTRAIT_TALL := 74.0
## 種類が多いときに、器をどこまで寄せて縮めるか。
const TALL_PER_STEP := 1.16

var _name := ""
var _keys: Array[String] = []
var _portrait := false
var _change := SandWord.make(CHANGE, SandWord.On.SAND)
var _vessels := Node2D.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_vessels)
	add_child(_change)
	_change.pressed.connect(func() -> void: change_pressed.emit())


## いま選んでいるデッキを読み直す。
func reload() -> void:
	var decks := CardDeckSave.list_decks()
	_name = FIRST_DECK if decks.is_empty() else str(decks[CardDeckSave.selected_index()]["name"])
	_keys = vessel_keys()
	arrange(_portrait)


## 開くコマに器の絵をまとめて描くと長く止まるので、前の画面から頼んで、少しずつ描いておく。
static func prepare() -> void:
	HourglassForms.request(vessel_keys(), vessel_step(PORTRAIT_TALL))


## いま選んでいるデッキの砂時計。コスト順。
static func vessel_keys() -> Array[String]:
	var cards: Array[CardData] = []
	for card: CardData in CardDeckSave.selected_deck():
		if not card.is_spell and not cards.has(card):
			cards.append(card)
	cards.sort_custom(func(a: CardData, b: CardData) -> bool: return a.cost < b.cost)
	var keys: Array[String] = []
	for card in cards:
		if HourglassForms.has_vessel(card.art_key()):
			keys.append(card.art_key())
	return keys


## 器の絵を描く細かさの段。
static func vessel_step(tall: float) -> float:
	return HourglassForms.scale_for(tall * ScreenOrientation.pixel_scale())


func arrange(portrait: bool) -> void:
	_portrait = portrait
	position = Vector2(0.0, PORTRAIT_TOP if portrait else TOP)
	if portrait:
		var right := HORIZONTAL_ALIGNMENT_RIGHT
		_change.place(PORTRAIT_CHANGE_AT, PORTRAIT_CHANGE_PX, right, PORTRAIT_CHANGE_REACH)
	else:
		_change.place(CHANGE_AT, CHANGE_PX)
	_line_up()
	queue_redraw()


func _line_up() -> void:
	var row := PORTRAIT_ROW if _portrait else ROW
	var step := PORTRAIT_STEP if _portrait else STEP
	step = minf(step, (row.y - row.x) / maxi(_keys.size() - 1, 1))
	var tall := minf(PORTRAIT_TALL if _portrait else TALL, step * TALL_PER_STEP)
	while _vessels.get_child_count() < _keys.size():
		_vessels.add_child(HourglassVessel.new())
	for i in _vessels.get_child_count():
		var vessel: HourglassVessel = _vessels.get_child(i)
		vessel.visible = i < _keys.size()
		if not vessel.visible:
			continue
		vessel.position = Vector2(row.x + i * step, row.z)
		vessel.show_form(_keys[i], tall, tall * ScreenOrientation.pixel_scale())
		vessel.pour(0.5, 0.5)


func _draw() -> void:
	var palette := SandPalette.today()
	var label_at := PORTRAIT_LABEL_AT if _portrait else LABEL_AT
	var label_px := PORTRAIT_LABEL_PX if _portrait else LABEL_PX
	SandText.line(self, LABEL, label_at, label_px, palette.ink_soft)
	var at := PORTRAIT_NAME_AT if _portrait else NAME_AT
	var px := PORTRAIT_NAME_PX if _portrait else NAME_PX
	var room := PORTRAIT_NAME_ROOM if _portrait else NAME_ROOM
	SandText.line(self, _name, at, px, palette.ink, HORIZONTAL_ALIGNMENT_LEFT, room)
