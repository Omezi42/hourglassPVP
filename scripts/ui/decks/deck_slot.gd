class_name DeckSlot
extends SandTap
## 砂の上に置いたデッキ1つ(GameDesign.md 9章「デッキ一覧」)。先頭の砂時計と名前。足りない枚数か「前回」が
## あれば名前の下に添え、並び替えのあいだは「‹」「›」が出る。

signal move_pressed(offset: int)

const LAST_USED := "前回"
const SHORT := "%d枚不足"
const NEW_LABEL := "新しく作る"
const HOVER_RISE := 4.0
const PRESS_SINK := 3.0
const FADED := 0.5
const SHADOW_AT := Vector2(0.06, 0.0)
const SHADOW := Vector2(0.42, 0.06)
const SHADOW_ALPHA := 0.4
const BAR := 4.0
## 名前と、右隣の器のあいだ。
const NAME_MARGIN := 18.0
const LOCK_RADIUS := 0.62
const LOCK_GAP := 0.45
const BASELINE := 0.36
## 長い名前は、字をこれより小さくするかわりに2行へ折る。折ったときの字の大きさと行の送り。
const SHRINK_LIMIT := 0.74
const FOLDED := 0.86
const FOLDED_LEADING := 1.18
## 名前の足元から2行目の足元まで(2行目の字の大きさの倍数)と、選んだ線まで。
const SUB_DROP := 1.7
const BAR_DROP := 0.3
const PIT := Vector2(0.38, 0.10)
const PIT_ALPHA := 0.42
const PIT_LIGHT := 0.35


## 大きさごとの置き方。座標は枠の左上から。
class Look:
	extends RefCounted
	var size: Vector2
	## 器の足元と高さ。
	var foot: Vector2
	var tall: float
	## 名前の左端と、名前と2行目を合わせた高さの真ん中。
	var name_at: Vector2
	var name_px: int
	var sub_px: int
	## 器の真下へ、中央でそろえて名前を置く。
	var centered := false

	static func make(numbers: Array) -> Look:
		var look := Look.new()
		look.size = numbers[0]
		look.foot = numbers[1]
		look.tall = numbers[2]
		look.name_at = numbers[3]
		look.name_px = numbers[4]
		look.sub_px = numbers[5]
		look.centered = is_equal_approx(look.foot.x, look.name_at.x)
		return look


## 並び替えの矢印。
class MoveTap:
	extends SandTap
	const HALF := 0.34
	const TOUCH := Vector2(16.0, 24.0)
	const OFF := 0.25
	const NUDGE := 3.0
	var way := 1.0

	func _init(p_way: float) -> void:
		super()
		way = p_way
		reach = TOUCH

	func _draw() -> void:
		var ink := SandPalette.today().ink
		ink.a = OFF if disabled else 1.0
		var at := size * 0.5 + Vector2(NUDGE * way * _hover, 0.0)
		SandText.chevron(self, at, size.y * HALF, ink, way)


var deck_name := ""
var cards: Array = []
var shortage := 0
var chosen := false:
	set(value):
		chosen = value
		queue_redraw()
var last_used := false
## 対局に使えない(持っていないカードが入っている)。
var faded := false
var is_new := false
## くぼみに添える字。空なら、くぼみだけを出す。
var new_label := NEW_LABEL
var look: Look
var _lead: CardData
var _moves: Array[MoveTap] = []
var _glide: Tween


static func make(deck: Dictionary) -> DeckSlot:
	var slot := DeckSlot.new()
	slot.deck_name = str(deck.get("name", CardDeckSave.DEFAULT_NAME))
	slot.cards = deck.get("cards", [])
	slot.shortage = int(deck.get("shortage", 0))
	var face := CardLibrary.find_by_id(str(deck.get("face", "")))
	slot._lead = lead_of(slot.cards) if face == null else face
	return slot


## デッキの顔になる、先頭の砂時計。砂時計が1つも無ければ null。
static func lead_of(deck: Array) -> CardData:
	var kinds := DeckDune.kinds_of(deck)
	for card in kinds:
		if HourglassForms.has_vessel(card.art_key()):
			return card
	return null if kinds.is_empty() else kinds[0]


static func make_new() -> DeckSlot:
	var slot := DeckSlot.new()
	slot.is_new = true
	return slot


func fit(p_look: Look) -> void:
	look = p_look
	size = look.size
	for i in _moves.size():
		var side := look.sub_px * 1.6
		_moves[i].size = Vector2(side, side)
		var x := look.name_at.x + i * (side + MoveTap.TOUCH.x * 2.0)
		_moves[i].position = Vector2(x, _sub_base() - side * 0.5 - look.sub_px * BASELINE)
	queue_redraw()


## 器の立つ範囲(親の座標)。
func vessel_rect() -> Rect2:
	var wide := look.tall * HourglassForms.BOX.x / HourglassForms.BOX.y
	return Rect2(position + look.foot - Vector2(wide * 0.5, look.tall), Vector2(wide, look.tall))


## 並び替えの矢印を出す・しまう。
func show_moves(on: bool, can_back: bool, can_forth: bool) -> void:
	disabled = on
	if on and _moves.is_empty():
		for way: float in [-1.0, 1.0]:
			var tap := MoveTap.new(way)
			tap.pressed.connect(func() -> void: move_pressed.emit(int(way)))
			add_child(tap)
			_moves.append(tap)
	for move in _moves:
		move.visible = on
	if on:
		fit(look)
	for i in _moves.size():
		_moves[i].disabled = not (can_back if i == 0 else can_forth)
		_moves[i].queue_redraw()
	queue_redraw()


## 新しい位置へ滑る。
func glide(to: Vector2, seconds: float) -> void:
	if _glide != null and _glide.is_valid():
		_glide.kill()
	_glide = create_tween()
	_glide.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	_glide.tween_property(self, "position", to, seconds)


func _sorting() -> bool:
	return not _moves.is_empty() and _moves[0].visible


func _draw() -> void:
	if look == null:
		return
	var palette := SandPalette.today()
	var lift := _press * PRESS_SINK - _hover * (1.0 - _press) * HOVER_RISE
	var ink := palette.ink
	var soft := palette.ink_soft
	if is_new:
		_draw_pit(palette)
		var at := look.name_at + Vector2(0.0, look.name_px * BASELINE)
		SandText.line(self, new_label, at, look.name_px, ink, HORIZONTAL_ALIGNMENT_LEFT, _room())
		return
	if faded:
		ink.a = FADED
	var ci := get_canvas_item()
	var shade := Color(palette.plate_low, SHADOW_ALPHA)
	UiKit.glow(ci, look.foot + SHADOW_AT * look.tall, SHADOW * look.tall, shade)
	if _lead != null:
		var tint := Color(1.0, 1.0, 1.0, FADED) if faded else Color.WHITE
		SandMarks.likeness(self, look.foot + Vector2(0.0, lift), look.tall, _lead, tint)
	var px := _name_px()
	var align := HORIZONTAL_ALIGNMENT_CENTER if look.centered else HORIZONTAL_ALIGNMENT_LEFT
	var at := Vector2(look.name_at.x, _name_base())
	var wide := 0.0
	for row in _rows():
		wide = maxf(wide, SandText.line(self, row, at, px, ink, align, _room()))
		at.y += px * FOLDED_LEADING
	if not _sorting():
		_draw_sub(Vector2(look.name_at.x, _sub_base()), soft)
	if chosen:
		var left := look.name_at.x - (wide * 0.5 if look.centered else 0.0)
		draw_rect(Rect2(left, _bar_y(), wide, BAR), palette.plate_top)


func _room() -> float:
	return size.x - NAME_MARGIN if look.centered else size.x - look.name_at.x - NAME_MARGIN


## 名前の行。1行に収めると字が小さくなりすぎるときだけ、2行に折る。
func _rows() -> PackedStringArray:
	if SandText.fit(deck_name, look.name_px, _room()) >= look.name_px * SHRINK_LIMIT:
		return [deck_name]
	var rows := SandText.paragraph(deck_name, roundi(look.name_px * FOLDED), _room())
	return rows if rows.size() == 2 else PackedStringArray([deck_name])


func _name_px() -> int:
	return look.name_px if _rows().size() == 1 else roundi(look.name_px * FOLDED)


func _has_sub() -> bool:
	return shortage > 0 or last_used or _sorting()


## 名前の最初の行の足元。名前と2行目を合わせて、`name_at` の高さの真ん中にそろえる。
func _name_base() -> float:
	var tall := (_rows().size() - 1) * _name_px() * FOLDED_LEADING
	if _has_sub():
		tall += look.sub_px * SUB_DROP
	return look.name_at.y + _name_px() * BASELINE - tall * 0.5


func _sub_base() -> float:
	var last := (_rows().size() - 1) * _name_px() * FOLDED_LEADING
	return _name_base() + last + look.sub_px * SUB_DROP


func _bar_y() -> float:
	var drop := look.name_px * BAR_DROP
	return _sub_base() + drop - (0.0 if _has_sub() else look.sub_px * SUB_DROP)


## 足りない枚数を先に、無ければ「前回」。
func _draw_sub(at: Vector2, color: Color) -> void:
	if shortage > 0:
		var radius := look.sub_px * LOCK_RADIUS
		UiPaint.draw_lock(self, at + Vector2(radius, -look.sub_px * BASELINE), radius)
		at.x += radius * 2.0 + look.sub_px * LOCK_GAP
		SandText.line(self, SHORT % shortage, at, look.sub_px, SandPalette.today().ink)
	elif last_used:
		SandText.line(self, LAST_USED, at, look.sub_px, color)


## 「新しく作る」の、砂の空のくぼみ。
func _draw_pit(palette: SandPalette) -> void:
	var ci := get_canvas_item()
	var radii := PIT * look.tall * (1.0 + 0.08 * _hover)
	var at := Vector2(look.foot.x, look.name_at.y + look.name_px * BASELINE)
	var light := Color(palette.sand_hi, PIT_LIGHT + 0.4 * _hover)
	UiKit.fill(ci, UiKit.ellipse(at + Vector2(0.0, 2.0), radii + Vector2.ONE * 2.0), light)
	UiKit.fill(ci, UiKit.ellipse(at, radii), Color(palette.ink, PIT_ALPHA + 0.15 * _hover))


static func average(deck: Array) -> float:
	var total := 0
	for card: CardData in deck:
		total += card.cost
	return float(total) / maxf(deck.size(), 1.0)
