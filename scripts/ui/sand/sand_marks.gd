class_name SandMarks
extends RefCounted
## 札と駒に載せる小さな印(GameDesign.md 9章)。コスト・攻撃力・体力の数字と、カード固有の紋章。
## 形は夜の色で縁取った1色の面にする。長さはすべて呼び出し側が決めた半径からの比で持つ。

const RIM := 2.0
## 菱形(コスト)の半対角。円と同じ大きさに見えるよう少し大きくする。
const DIAMOND := 1.14
const NUMBER_FONT := 1.45
const TAG_PAD := 0.95
const TAG_TALL := 1.45
const BASELINE := 0.36
const SEAL_RIM := 1.14
const SEAL_ICON := 1.65
## 器の代わりに紋章を置くときの半径(器の高さに対する比)。
const LIKENESS_SEAL := 0.38
## 立っている器に添える数字(器の高さに対する比)。コストは左肩、攻撃力と体力は足元の左右。
const COST_AT := Vector2(-0.33, -0.90)
const STAT_AT := Vector2(0.32, -0.15)
const STAND_RADIUS := 0.125
const STAND_RADIUS_MIN := 9.0
## 砂の山(進み)。罫の太さ・濃さと、高さに対する いちばん短い山・左の低さ・右の裾。
const HEAP_LINE := 2.0
const HEAP_LINE_ALPHA := 0.26
const HEAP_MIN := 3.0
const HEAP_LOW := 0.42
const HEAP_TOE := 2.4


## コストは菱形、攻撃力と体力は円。
static func number(
	canvas: CanvasItem,
	font: Font,
	at: Vector2,
	radius: float,
	value: int,
	color: Color,
	plate: Color,
	diamond := false,
	tint := Color.WHITE
) -> void:
	disc(canvas, at, radius, color, plate, diamond, tint)
	digits(canvas, font, at, radius, value, tint)


## 並べて置く数字1つ。`at` は並びの起点から。
class Mark:
	extends RefCounted
	var at: Vector2
	var radius := 0.0
	var color: Color
	var value := 0

	func _init(p_at: Vector2, p_radius: float, p_color: Color, p_value: int) -> void:
		at = p_at
		radius = p_radius
		color = p_color
		value = p_value


## コスト(菱形)と、攻撃力・体力(円。砂術では空)を、`origin` を起点に並べて描く。
## 下の面をすべて描いてから数字を続けて描く(面と字を交互に描くと、替わるたびに描画の回数が増えるため)。
static func group(
	canvas: CanvasItem,
	origin: Vector2,
	cost: Mark,
	stats: Array[Mark],
	plate: Color,
	tint := Color.WHITE
) -> void:
	disc(canvas, origin + cost.at, cost.radius, cost.color, plate, true, tint)
	var ci := canvas.get_canvas_item()
	var key := [&"sand_stats", plate, tint]
	for mark in stats:
		key.append_array([mark.at, mark.radius, mark.color])
	ShapeCache.draw(
		ci,
		key,
		origin,
		func(from: Vector2) -> void:
			for mark in stats:
				var color := mark.color * tint
				_number_shape(ci, from + mark.at, mark.radius, color, plate * tint, false)
	)
	var font := TextGlyphs.ui_font()
	for mark: Mark in [cost] + stats:
		digits(canvas, font, origin + mark.at, mark.radius, mark.value, tint)


## 数字の下の色の面。
static func disc(
	canvas: CanvasItem,
	at: Vector2,
	radius: float,
	color: Color,
	plate: Color,
	diamond := false,
	tint := Color.WHITE
) -> void:
	var ci := canvas.get_canvas_item()
	ShapeCache.draw(
		ci,
		[&"sand_number", radius, color, plate, diamond, tint],
		at,
		func(center: Vector2) -> void:
			_number_shape(ci, center, radius, color * tint, plate * tint, diamond)
	)


static func digits(
	canvas: CanvasItem,
	font: Font,
	at: Vector2,
	radius: float,
	value: int,
	tint := Color.WHITE,
	sharpness := 0.0
) -> void:
	var font_size := int(radius * NUMBER_FONT)
	var text := str(value)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	canvas.draw_string(
		font,
		at + Vector2(-width * 0.5, font_size * BASELINE),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		Color.WHITE * tint,
		TextServer.JUSTIFICATION_NONE,
		TextServer.DIRECTION_AUTO,
		TextServer.ORIENTATION_HORIZONTAL,
		sharpness
	)


static func _number_shape(
	ci: RID, at: Vector2, radius: float, color: Color, plate: Color, diamond: bool
) -> void:
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * (radius + RIM)), plate)
	if diamond:
		var half := radius * DIAMOND
		UiKit.fill(ci, _diamond(at, Vector2(half, half)), color)
	else:
		UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * radius), color)


## 紋章。暗い丸に、そのカードの砂の色の影。
static func seal(
	canvas: CanvasItem, at: Vector2, radius: float, card: CardData, tint := Color.WHITE
) -> void:
	var ci := canvas.get_canvas_item()
	var palette := SandPalette.of(HourglassForms.sand_color(card.art_key()))
	ShapeCache.draw(
		ci,
		[&"sand_seal", radius, palette.accent, tint],
		at,
		func(center: Vector2) -> void:
			UiKit.fill(
				ci, UiKit.ellipse(center, Vector2.ONE * radius * SEAL_RIM), palette.accent * tint
			)
			UiKit.fill(ci, UiKit.ellipse(center, Vector2.ONE * radius), palette.plate_low * tint)
	)
	var emblem := card.emblem
	if emblem == null:
		return
	var side := Vector2.ONE * radius * SEAL_ICON
	canvas.draw_texture_rect(emblem, Rect2(at - side * 0.5, side), false, palette.accent * tint)


## 枚数の札(「1/2」「×2」)。暗い丸い札に、今日の色の字。
static func tag(canvas: CanvasItem, at: Vector2, text: String, px: int) -> void:
	var palette := SandPalette.today()
	var box := Vector2(SandText.width_of(text, px) + px * TAG_PAD, px * TAG_TALL)
	var plate := Rect2(at - box * 0.5, box)
	UiKit.fill(canvas.get_canvas_item(), UiKit.rr(plate, box.y * 0.5), palette.plate_low)
	var foot := at + Vector2(0.0, px * BASELINE)
	SandText.line(canvas, text, foot, px, palette.accent, HORIZONTAL_ALIGNMENT_CENTER)


## 絵の入らない小さな表示に置く、そのカードの姿。器を `height` の高さで `foot`(足元の中央)に立てる。
## 砂術は紋章。
static func likeness(
	canvas: CanvasItem, foot: Vector2, height: float, card: CardData, tint := Color.WHITE
) -> void:
	if not HourglassForms.has_vessel(card.art_key()):
		seal(canvas, foot - Vector2(0.0, height * 0.5), height * LIKENESS_SEAL, card, tint)
		return
	var picture := HourglassArt.texture(card.art_key(), HourglassArt.State.FALLING)
	var box := HourglassForms.BOX * (height / HourglassForms.FOOT_Y)
	canvas.draw_texture_rect(picture, Rect2(foot - Vector2(box.x * 0.5, height), box), false, tint)


## 足元が原点、高さ `tall` の器に添えるコスト・攻撃力・体力。
static func numbers(canvas: CanvasItem, tall: float, card: CardData) -> void:
	var radius := maxf(tall * STAND_RADIUS, STAND_RADIUS_MIN)
	var cost := Mark.new(COST_AT * tall, radius, SandPalette.cost, card.cost)
	var stats: Array[Mark] = []
	if not card.is_spell:
		var at := STAT_AT * tall
		stats.append(Mark.new(at, radius, SandPalette.health, card.initial_health()))
		at.x = -at.x
		stats.append(Mark.new(at, radius, SandPalette.attack, card.initial_attack))
	group(canvas, Vector2.ZERO, cost, stats, SandPalette.today().plate_low)


## レアリティの菱形。左上の面だけを明るくして、金属の塊に見せる。
static func rarity(
	canvas: CanvasItem, at: Vector2, half: float, card: CardData, tint := Color.WHITE
) -> void:
	var ci := canvas.get_canvas_item()
	var metal := RarityPaint.color(card.rarity) * tint
	var plate := SandPalette.of(HourglassForms.sand_color(card.art_key())).plate_low * tint
	var wide := Vector2(1.25, 1.0)
	UiKit.fill(ci, _diamond(at, wide * half * 1.36), plate)
	UiKit.fill(ci, _diamond(at, wide * half), metal)
	var facet := [
		at - Vector2(half * 1.25, 0.0), at - Vector2(0.0, half), at + Vector2(half * 0.2, 0.0)
	]
	UiKit.fill(ci, PackedVector2Array(facet), metal.lightened(0.45))


static func _diamond(at: Vector2, half: Vector2) -> PackedVector2Array:
	return PackedVector2Array(
		[
			at - Vector2(half.x, 0.0),
			at - Vector2(0.0, half.y),
			at + Vector2(half.x, 0.0),
			at + Vector2(0.0, half.y)
		]
	)


## 知らせの赤い丸。`value` が0以下なら数を入れない。
static func notice(canvas: CanvasItem, at: Vector2, radius: float, value := 0) -> void:
	var ci := canvas.get_canvas_item()
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * radius), SandPalette.foe)
	if value > 0:
		digits(canvas, TextGlyphs.ui_font(), at, radius, value)


## 砂の山で見せる進み。`at` は左の足元で、右の端は砂が崩れる角度で落ちる。
static func heap(
	canvas: CanvasItem, at: Vector2, width: float, rate: float, height: float, palette: SandPalette
) -> void:
	canvas.draw_rect(Rect2(at, Vector2(width, HEAP_LINE)), Color(palette.text, HEAP_LINE_ALPHA))
	if rate <= 0.0:
		return
	var full := rate >= 1.0
	var end := width if full else maxf(width * rate, height * HEAP_MIN)
	var foot := Vector2(0.0, HEAP_LINE)
	var low := height if full else height * HEAP_LOW
	var toe := 0.0 if full else height * HEAP_TOE
	var points := PackedVector2Array(
		[
			at + foot,
			at - Vector2(0.0, low),
			at + Vector2(end - toe, -height),
			at + Vector2(end, 0.0) + foot,
		]
	)
	var stops := [[0.0, palette.sand_hi], [1.0, palette.sand_low]]
	UiKit.vgrad(canvas.get_canvas_item(), points, stops, true)
