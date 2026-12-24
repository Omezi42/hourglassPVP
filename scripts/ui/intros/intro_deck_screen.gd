class_name IntroDeckScreen
extends SandScreen
## みんなのデッキの1件(GameDesign.md 26章)。組み立てはデッキ一覧と同じで、空に紹介の字、砂丘に中身、
## 板に「デッキに追加」、手前の砂に自分のデッキの終わりと、次のくぼみ。

signal back_pressed

const POSE := "intro_deck"
const ADD := "デッキに追加"
const ADDED := "追加しました"
const OWN := "自分のデッキ"
const BACK_AT := Vector2(56.0, 60.0)
const BACK_PX := 34
const PORTRAIT_BACK_AT := Vector2(30.0, 80.0)
const PORTRAIT_BACK_PX := 44
const NAME_AT := Vector2(56.0, 146.0)
const NAME_PX := 44
const NAME_ROOM := 500.0
const PORTRAIT_NAME_AT := Vector2(32.0, 182.0)
const PORTRAIT_NAME_PX := 54
const PORTRAIT_NAME_ROOM := 656.0
## 名前の下の2行(紹介した人と日 / 枚数)。x は行の高さ、名前からの下がり。
const SUB_PX := 18
const SUB_DROPS := Vector2(36.0, 64.0)
const PORTRAIT_SUB_PX := 23
const PORTRAIT_SUB_DROPS := Vector2(46.0, 82.0)
## コメントの欄。字は大きいほうから試し、収まる最初の大きさで書く(x=字 / y=行の間 / z=1行目の足元)。
const COMMENT_X := 578.0
const COMMENT_ROOM := 646.0
const COMMENT_BOTTOM := 214.0
const COMMENT_SIZES: Array[Vector3] = [Vector3(18.0, 28.0, 116.0), Vector3(17.0, 26.0, 74.0)]
const PORTRAIT_COMMENT_X := 33.0
const PORTRAIT_COMMENT_ROOM := 654.0
const PORTRAIT_COMMENT_BOTTOM := 480.0
const PORTRAIT_COMMENT_SIZES: Array[Vector3] = [
	Vector3(23.0, 34.0, 312.0), Vector3(20.0, 29.0, 300.0)
]
const PLANK := Rect2(44.0, 472.0, 998.0, 110.0)
const PEEK_PLANK := Rect2(1060.0, 472.0, 176.0, 110.0)
const PLANK_TEXT := 84.0
const PLANK_PX := 46
const SIDE_PX := 19
const PORTRAIT_PLANK := Rect2(24.0, 888.0, 480.0, 140.0)
const PORTRAIT_PEEK_PLANK := Rect2(516.0, 888.0, 180.0, 140.0)
const PORTRAIT_PLANK_TEXT := 112.0
const PORTRAIT_PLANK_PX := 50
const PORTRAIT_SIDE_PX := 23
## 縦で、デッキ一覧の砂丘より下げる量(コメントの場所を空けるため)。
const PORTRAIT_DROP := 154.0
const OWN_AT := Vector2(56.0, 650.0)
const OWN_PX := 20
const PORTRAIT_OWN_AT := Vector2(33.0, 1066.0)
const PORTRAIT_OWN_PX := 24
## 自分のデッキの並び。`TAIL` 個と、次のくぼみ。
const SLOT_AT := Vector2(262.0, 566.0)
const SLOT_STEP := 318.0
const TAIL := 2
const PORTRAIT_SLOT_AT := Vector2(24.0, 1096.0)
const PORTRAIT_SLOT_STEP := 338.0
const PORTRAIT_TAIL := 1
const DUST := 16
const DUST_AREA := Vector2(22.0, 3.0)
const DUST_VELOCITY := Vector2(0.0, -120.0)
const DUST_SPREAD := Vector2(130.0, 60.0)
const DUST_LIFE := 0.5

var _intro: Dictionary = {}
var _lacking := 0
var _added := false
var _back := SandWord.make_back(IntroListScreen.TITLE)
var _head := Control.new()
var _reader := CardReader.new()
var _dune: DeckDune
var _plank := SandSlab.make(ADD, PLANK.size, PLANK_PX, SandSlab.Kind.MAIN)
var _peek_plank := SandSlab.make("", PEEK_PLANK.size, SIDE_PX, SandSlab.Kind.SIDE)
var _peek := CardDeckPeek.new()
var _shelf := Control.new()
var _pit: DeckSlot
var _grains := SandGrains.new()


func _init() -> void:
	super(POSE)
	visible = false
	_dune = DeckDune.new(_view, _reader, POSE, PORTRAIT_DROP)
	for part: Control in [_head, _shelf]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_head.draw.connect(_draw_head)
	for part: Node in [_head, _dune, _shelf, _back, _grains]:
		face.add_child(part)
	add_child(_reader)


func _ready() -> void:
	# 板は手前の砂に埋まるので、いちばん手前の砂の面のすぐ奥へ置く。
	var behind := _view.ledge(SandLand.front_count(POSE) - 2)
	for plank: SandSlab in [_plank, _peek_plank]:
		behind.add_child(plank)
	_back.pressed.connect(back_pressed.emit)
	_plank.pressed.connect(_add)
	_peek_plank.pressed.connect(_open_peek)
	add_child(_peek)
	apply_orientation(ScreenOrientation.is_portrait())


func open(intro: Dictionary) -> void:
	_intro = intro
	_lacking = CardDeckSave.shortage(intro["cards"])
	_added = false
	_peek.close()
	_dune.show_deck(intro["cards"], false)
	_dress()


func apply_orientation(to_portrait: bool) -> void:
	_peek.apply_orientation(to_portrait)
	super(to_portrait)


func _compose() -> void:
	if not is_node_ready():
		return
	if portrait:
		_back.place(PORTRAIT_BACK_AT, PORTRAIT_BACK_PX)
	else:
		_back.place(BACK_AT, BACK_PX)
	_dune.arrange(portrait)
	_seat(
		_plank, PORTRAIT_PLANK if portrait else PLANK, PORTRAIT_PLANK_PX if portrait else PLANK_PX
	)
	_seat(
		_peek_plank,
		PORTRAIT_PEEK_PLANK if portrait else PEEK_PLANK,
		PORTRAIT_SIDE_PX if portrait else SIDE_PX
	)
	_dress()


func _seat(plank: SandSlab, rect: Rect2, px: int) -> void:
	plank.position = rect.position
	plank.custom_minimum_size = rect.size
	plank.size = rect.size
	plank.font_size = px
	plank.text_height = PORTRAIT_PLANK_TEXT if portrait else PLANK_TEXT
	plank.queue_redraw()


func _dress() -> void:
	if _intro.is_empty():
		return
	_plank.label = ADDED if _added else ADD
	_plank.disabled = _added
	_peek_plank.label = CardDeckListScreen.PEEK % (_intro["cards"] as Array).size()
	_show_own()
	_head.queue_redraw()


# --- 空の字 -------------------------------------------------------------


func _draw_head() -> void:
	if _intro.is_empty():
		return
	var palette := SandPalette.today()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var at := PORTRAIT_NAME_AT if portrait else NAME_AT
	var px := PORTRAIT_NAME_PX if portrait else NAME_PX
	var room := PORTRAIT_NAME_ROOM if portrait else NAME_ROOM
	SandText.line(_head, _intro["name"], at, px, palette.text, left, room)
	var drops := PORTRAIT_SUB_DROPS if portrait else SUB_DROPS
	px = PORTRAIT_SUB_PX if portrait else SUB_PX
	IntroWords.credit(_head, _intro, at + Vector2(1.0, drops.x), px)
	at += Vector2(1.0, drops.y)
	if _lacking > 0:
		var warning := CardDeckListScreen.SHORT % _lacking
		SandText.line(_head, warning, at, px, palette.accent, left, room)
	else:
		var sum := CardDeckListScreen.summary(_intro["cards"])
		SandText.line(_head, sum, at, px, palette.soft, left, room)
	_draw_comment(palette)
	at = PORTRAIT_OWN_AT if portrait else OWN_AT
	SandText.line(_head, OWN, at, PORTRAIT_OWN_PX if portrait else OWN_PX, palette.ink)


func _draw_comment(palette: SandPalette) -> void:
	var room := PORTRAIT_COMMENT_ROOM if portrait else COMMENT_ROOM
	var bottom := PORTRAIT_COMMENT_BOTTOM if portrait else COMMENT_BOTTOM
	var sizes := PORTRAIT_COMMENT_SIZES if portrait else COMMENT_SIZES
	var text: String = _intro["comment"]
	var rows := PackedStringArray()
	var look := Vector3.ZERO
	for size_of: Vector3 in sizes:
		look = size_of
		rows = IntroWords.full(text, int(look.x), room)
		if look.z + look.y * (rows.size() - 1) <= bottom:
			break
	if look.z + look.y * (rows.size() - 1) > bottom:
		# 改行の多い文は、改行をつめて収める。
		rows = IntroWords.full(" ".join(text.split("\n", false)), int(look.x), room)
	var at := Vector2(PORTRAIT_COMMENT_X if portrait else COMMENT_X, look.z)
	for row in rows:
		SandText.line(_head, row, at, int(look.x), palette.text)
		at.y += look.y


# --- 自分のデッキ --------------------------------------------------------


## 自分のデッキの終わりの方と、次のくぼみ(足した後は、足したデッキ)を並べる。
func _show_own() -> void:
	for child in _shelf.get_children():
		_shelf.remove_child(child)
		child.queue_free()
	_pit = null
	var count := PORTRAIT_TAIL if portrait else TAIL
	var decks := CardDeckSave.list_decks()
	var tail := decks.slice(-count - 1) if _added else decks.slice(-count)
	for deck: Dictionary in tail:
		_put_slot(DeckSlot.make(deck))
	if _added:
		(_shelf.get_child(-1) as DeckSlot).chosen = true
	else:
		_pit = DeckSlot.make_new()
		_pit.new_label = ""
		_put_slot(_pit)


func _put_slot(slot: DeckSlot) -> void:
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.fit(DeckSlot.Look.make(DeckSlots.TALL if portrait else DeckSlots.BIG))
	var at := PORTRAIT_SLOT_AT if portrait else SLOT_AT
	at.x += (PORTRAIT_SLOT_STEP if portrait else SLOT_STEP) * _shelf.get_child_count()
	slot.position = at
	_shelf.add_child(slot)


# --- 操作 ---------------------------------------------------------------


## 先頭の砂時計が、砂丘からくぼみへ飛ぶ。着くまで、くぼみは空のまま見せる。
func _add() -> void:
	CardDeckSave.add_deck(_intro["name"], _intro["cards"])
	_added = true
	_plank.label = ADDED
	_plank.disabled = true
	var lead := DeckSlot.lead_of(_intro["cards"])
	if lead == null:
		_land()
		return
	VesselFlight.fly(face, lead, _dune.body_of(lead), _pit.vessel_rect(), _land)


func _land() -> void:
	var foot := _pit.position + _pit.look.foot
	_show_own()
	var palette := SandPalette.today()
	var colors := [palette.sand_hi, palette.sand_mid]
	var spray := SandGrains.spray(DUST, colors, DUST_AREA, DUST_VELOCITY)
	spray.spread = DUST_SPREAD
	spray.life = DUST_LIFE
	_grains.burst(foot, spray)
	SoundBank.play(SoundBank.Sfx.SETTLE)


func _open_peek() -> void:
	_peek.open(_intro["name"], _intro["cards"])
