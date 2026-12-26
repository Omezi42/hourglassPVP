class_name CardFaceInk
extends RefCounted
## 札の面の絵の上へ描くもの(GameDesign.md 9章「カードの面」「札で読む」・Architecture.md 10.25節)。
## 手札の大きさ(`open` = 0)と読む大きさ(`open` = 1)で置き方が違い、間はなめらかにつながる。
##
## 長さは「札の幅 = 118」を1単位にし、位置は札の左上から測る。`paint()` は部品を1つ、
## `at` を中心に、1単位 = `d` 画素で描く。置く場所は `spot()` が返す。

enum Part { RARITY, COST, ATTACK, HEALTH, NAME, BRIEF, FULL }

const WIDTH := CardFaceArt.WIDTH
const REST_HEIGHT := 158.0
const OPEN_HEIGHT := 176.0
const SPELL_OPEN_HEIGHT := 178.0
const REST_GROUND := REST_HEIGHT * CardFaceArt.GROUND_RATIO
const OPEN_GROUND := 84.0
const SPELL_OPEN_GROUND := 100.0

const EDGE := 13.0
const COST_RADIUS := 12.0
const STAT_INSET := 14.0
const STAT_RADIUS := 12.0
const RARITY_HALF := 4.2
## 菱形を砂地の線から上げる量。下の角が名前の字に触れないところまで。
const RARITY_RAISE := 3.0
## 読む大きさでは、四隅の印を札に対して小さくして文に場所を譲る。
const OPEN_MARK := 0.78
const OPEN_STAT_INSET := 14.7
const OPEN_STAT_RAISE := 2.0
const NAME_PX := 14.0
const OPEN_NAME_PX := 11.0
const NAME_DROP := 17.0
const NAME_ROOM := WIDTH - 10.0
## 一言を載せない札の名前。砂地の中央に大きく置く。
const LONE_NAME_PX := 19.0
const LONE_NAME_DROP := 44.0
## 砂時計の名前は、両脇の数字の丸に掛からない幅へ収める。
const UNIT_NAME_ROOM := WIDTH - 46.0
const BRIEF_PX := 11.6
const BRIEF_ONE := 33.5
const BRIEF_TWO := 31.0
const BRIEF_PITCH := 13.4
const BRIEF_ROOM := WIDTH - 7.8
## 文字の大きさ「大」で行の間を広げる上限(手札の砂地に2段が収まるところまで)。
const LARGE_PITCH := 1.14

const WHEN_PX := 6.6
const WHEN_PITCH := 1.35
const WHAT_PX := 8.6
const WHAT_PITCH := 1.42
const BLOCK_GAP := 4.2
const FULL_TOP := 21.0
const FULL_ROOM := WIDTH - 17.0
const FULL_BOTTOM := 7.0
const FULL_BOTTOM_STATUS := 13.0
const FULL_SMALLEST := 0.62
const FULL_STEP := 0.04
## 余った高さのうち、文の上へ空ける割合と上限。
const FULL_SINK := 0.36
const FULL_SINK_MAX := 11.0
const STAT_WORD_PX := 5.2
const STAT_WORD_DROP := 6.6
const STATUS_PX := 6.2
const STATUS_BOTTOM := 6.0
## 盤面しだいで下がった・上がったコストの色。
const COST_DOWN := UiPalette.GOOD
const COST_UP := UiPalette.FOE


## 札に出す値。
class Look:
	extends RefCounted
	var card: CardData
	var palette: SandPalette
	var cost := 0
	var attack := 0
	var health := 0
	var brief := PackedStringArray()
	## 一言を載せず、名前を大きくする(札が小さく並ぶ縦の一覧)。
	var name_only := false
	## 全文の段落(`CardWords`)。
	var blocks := []
	## いまの状態の1行。
	var status := ""
	## 動かない札の明るさ(動く札は部品ごとに `modulate` で落とす)。
	var tint := Color.WHITE

	func _init(p_card: CardData) -> void:
		card = p_card
		palette = SandPalette.of(HourglassForms.sand_color(card.art_key()))
		cost = card.cost
		attack = card.initial_attack
		health = card.initial_health()
		brief = CardWords.brief(card)

	func parts() -> Array[Part]:
		var found: Array[Part] = [Part.COST, Part.NAME]
		if not name_only:
			found.append_array([Part.BRIEF, Part.FULL])
		if not card.is_spell:
			found.append_array([Part.ATTACK, Part.HEALTH])
		if RarityPaint.marked(card):
			found.append(Part.RARITY)
		return found


## 部品の中心と、描く大きさ(手札の大きさでの寸法に対する比)。
class Spot:
	extends RefCounted
	var at: Vector2
	var zoom := 1.0

	func _init(p_at: Vector2, p_zoom := 1.0) -> void:
		at = p_at
		zoom = p_zoom


static func height(card: CardData, open: float) -> float:
	return lerpf(REST_HEIGHT, SPELL_OPEN_HEIGHT if card.is_spell else OPEN_HEIGHT, open)


static func ground(card: CardData, open: float) -> float:
	return lerpf(REST_GROUND, SPELL_OPEN_GROUND if card.is_spell else OPEN_GROUND, open)


static func spot(part: Part, look: Look, open: float) -> Spot:
	var line := ground(look.card, open)
	var mark := lerpf(1.0, OPEN_MARK, open)
	var stat_x := lerpf(STAT_INSET, OPEN_STAT_INSET, open)
	var stat_y := line - OPEN_STAT_RAISE * open
	match part:
		Part.RARITY:
			return Spot.new(Vector2(WIDTH * 0.5, line - RARITY_RAISE * mark), mark)
		Part.COST:
			return Spot.new(Vector2.ONE * EDGE * mark, mark)
		Part.ATTACK:
			return Spot.new(Vector2(stat_x, stat_y), mark)
		Part.HEALTH:
			return Spot.new(Vector2(WIDTH - stat_x, stat_y), mark)
		Part.NAME:
			if look.name_only:
				return Spot.new(Vector2(WIDTH * 0.5, line + LONE_NAME_DROP))
			var rest := _name_px(look.card, NAME_PX)
			var now := lerpf(rest, _name_px(look.card, OPEN_NAME_PX), open)
			return Spot.new(Vector2(WIDTH * 0.5, line + NAME_DROP * _pitch()), now / rest)
	return Spot.new(Vector2(WIDTH * 0.5, line))


static func paint(canvas: CanvasItem, part: Part, look: Look, at: Vector2, d: float) -> void:
	match part:
		Part.RARITY:
			SandMarks.rarity(canvas, at, RARITY_HALF * d, look.card, look.tint)
		Part.COST:
			_number(canvas, look, at, COST_RADIUS * d, look.cost, cost_color(look))
		Part.ATTACK:
			_number(canvas, look, at, STAT_RADIUS * d, look.attack, SandPalette.attack)
		Part.HEALTH:
			_number(canvas, look, at, STAT_RADIUS * d, look.health, SandPalette.health)
		Part.NAME:
			_name(canvas, look, at, d)
		Part.BRIEF:
			_brief(canvas, look, at, d)
		Part.FULL:
			_full(canvas, look, at, d)


## 動かない札の字と印をすべて描く。`corner` は札の左上。
static func paint_rest(canvas: CanvasItem, look: Look, corner: Vector2, d: float) -> void:
	for part in look.parts():
		if part in [Part.NAME, Part.BRIEF, Part.RARITY]:
			paint(canvas, part, look, corner + spot(part, look, 0.0).at * d, d)
	var cost := SandMarks.Mark.new(
		spot(Part.COST, look, 0.0).at * d, COST_RADIUS * d, cost_color(look), look.cost
	)
	var stats: Array[SandMarks.Mark] = []
	if not look.card.is_spell:
		var radius := STAT_RADIUS * d
		var at := spot(Part.ATTACK, look, 0.0).at * d
		stats.append(SandMarks.Mark.new(at, radius, SandPalette.attack, look.attack))
		at = spot(Part.HEALTH, look, 0.0).at * d
		stats.append(SandMarks.Mark.new(at, radius, SandPalette.health, look.health))
	SandMarks.group(canvas, corner, cost, stats, look.palette.plate_low, look.tint)


static func _name(canvas: CanvasItem, look: Look, at: Vector2, d: float) -> void:
	var ink := look.palette.ink * look.tint
	var room := _name_room(look.card)
	var px := _name_px(look.card, NAME_PX)
	if look.name_only:
		room = NAME_ROOM
		var wide := CardFaceType.plain_width(look.card.display_name)
		px = minf(LONE_NAME_PX * TextSize.factor(), room / wide)
	CardFaceType.line(canvas, look.card.display_name, px * d, at, ink, room * d)


## コストだけは菱形。
static func _number(
	canvas: CanvasItem, look: Look, at: Vector2, radius: float, value: int, color: Color
) -> void:
	var font := TextGlyphs.ui_font()
	var diamond := color != SandPalette.attack and color != SandPalette.health
	var plate := look.palette.plate_low
	SandMarks.number(canvas, font, at, radius, value, color, plate, diamond, look.tint)


static func cost_color(look: Look) -> Color:
	if look.cost == look.card.cost:
		return SandPalette.cost
	return COST_DOWN if look.cost < look.card.cost else COST_UP


static func _name_room(card: CardData) -> float:
	return NAME_ROOM if card.is_spell else UNIT_NAME_ROOM


static func _name_px(card: CardData, base: float) -> float:
	return minf(
		base * TextSize.factor(), _name_room(card) / CardFaceType.plain_width(card.display_name)
	)


static func _pitch() -> float:
	return minf(TextSize.factor(), LARGE_PITCH)


## 手札の一言。`at` は砂地の始まりの中央。
static func _brief(canvas: CanvasItem, look: Look, at: Vector2, d: float) -> void:
	var pitch := _pitch()
	var y := (BRIEF_ONE if look.brief.size() == 1 else BRIEF_TWO) * pitch
	var px := BRIEF_PX * TextSize.factor() * d
	for line in look.brief:
		var foot := at + Vector2(0.0, y * d)
		var ink := look.palette.ink * look.tint
		CardFaceType.line(canvas, line, px, foot, ink, BRIEF_ROOM * d)
		y += BRIEF_PITCH * pitch


## 全文と、数字に添える語と、いまの状態の1行。「いつ」を小さく、「何が起こる」を大きく。
static func _full(canvas: CanvasItem, look: Look, at: Vector2, d: float) -> void:
	var line := ground(look.card, 1.0)
	var bottom := height(look.card, 1.0) - line
	var room := bottom - FULL_TOP - (FULL_BOTTOM if look.status.is_empty() else FULL_BOTTOM_STATUS)
	var fit := TextSize.factor()
	while fit > FULL_SMALLEST and _full_height(look.blocks, fit) > room:
		fit -= FULL_STEP
	var spare := maxf(room - _full_height(look.blocks, fit), 0.0)
	var y := FULL_TOP + minf(spare * FULL_SINK, FULL_SINK_MAX)
	var ink := look.palette.ink
	var soft := look.palette.ink_soft
	for block: Array in look.blocks:
		var when: String = block[0]
		if not when.is_empty():
			y += WHEN_PX * WHEN_PITCH * fit
			var foot := at + Vector2(0.0, y * d)
			CardFaceType.line(canvas, when, WHEN_PX * fit * d, foot, soft, FULL_ROOM * d)
		for text in CardFaceType.wrap(block[1], FULL_ROOM / (WHAT_PX * fit)):
			y += WHAT_PX * WHAT_PITCH * fit
			CardFaceType.row(canvas, text, WHAT_PX * fit * d, at + Vector2(0.0, y * d), ink)
		y += BLOCK_GAP * fit
	if not look.status.is_empty():
		var foot := at + Vector2(0.0, (bottom - STATUS_BOTTOM) * d)
		CardFaceType.line(canvas, look.status, STATUS_PX * d, foot, soft, FULL_ROOM * d)
	if look.card.is_spell:
		return
	var side := WIDTH * 0.5 - OPEN_STAT_INSET
	var drop := STAT_RADIUS * OPEN_MARK + STAT_WORD_DROP - OPEN_STAT_RAISE
	for word: Array in [["攻撃力", -side], ["体力", side]]:
		var foot := at + Vector2(word[1], drop) * d
		CardFaceType.line(canvas, word[0], STAT_WORD_PX * d, foot, soft, FULL_ROOM * d)


static func _full_height(blocks: Array, fit: float) -> float:
	var total := 0.0
	for block: Array in blocks:
		total += BLOCK_GAP * fit
		if not str(block[0]).is_empty():
			total += WHEN_PX * WHEN_PITCH * fit
		var rows := CardFaceType.wrap(block[1], FULL_ROOM / (WHAT_PX * fit)).size()
		total += rows * WHAT_PX * WHAT_PITCH * fit
	return total
