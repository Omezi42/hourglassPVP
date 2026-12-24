class_name ShopPackFacts
extends Control
## 選んだ弾の中身(GameDesign.md 21章「パック」)。名前・枚数・テーマ、出る確率の横棒2本、レジェンド確定までの残り。
## **出る確率を見せずに引かせない**ため、`PackDefinition` の値をそのまま帯の長さにする。

const COUNTS := "1パック%d枚 全%d種"
const THEME_TAIL := "の刻"
const FIRST_SLOTS := "1〜%d枚目"
const LAST_SLOT := "%d枚目"
const PITY := "レジェンド確定まで"
const PITY_LEFT := "あと %dパック"

const NAME_AT := Vector2(440.0, 156.0)
const NAME_PX := 48
const COUNTS_GAP := 32.0
const COUNTS_PX := 16
const THEMES_AT := Vector2(442.0, 190.0)
const THEMES_PX := 17
const ODDS_AT := Vector2(442.0, 220.0)
const ODDS_WIDE := 492.0
const ODDS_LABEL := 74.0
const ODDS_PX := 14
const ODDS_STEP := 50.0
const PITY_AT := Vector2(442.0, 362.0)
const PITY_PX := Vector2i(16, 20)
const HEAP_DROP := 22.0
const HEAP_TALL := 10.0

const PORTRAIT_NAME_AT := Vector2(394.0, 316.0)
const PORTRAIT_NAME_PX := 56
const PORTRAIT_COUNTS_AT := Vector2(396.0, 354.0)
const PORTRAIT_PX := 22
const PORTRAIT_THEMES_AT := Vector2(396.0, 394.0)
const PORTRAIT_ROOM := 300.0
const PORTRAIT_LEADING := 31.0
const PORTRAIT_PITY_AT := Vector2(396.0, 536.0)
const PORTRAIT_PITY_DROP := 42.0
const PORTRAIT_PITY_PX := 30
const PORTRAIT_HEAP_DROP := 74.0
const PORTRAIT_HEAP_WIDE := 290.0
const PORTRAIT_ODDS_AT := Vector2(40.0, 966.0)
const PORTRAIT_ODDS_WIDE := 640.0
const PORTRAIT_ODDS_LABEL := 104.0
const PORTRAIT_ODDS_PX := 21
const PORTRAIT_ODDS_STEP := 62.0

const BAR := 18.0
const BAR_GAP := 2.0
## どんなに低い確率でも、帯の中で見える幅。
const BAR_MIN := 5.0
const DOT := 0.27
const DOT_DROP := 0.92
const KEY_DROP := 1.28
const KEY_GAP := 15.0
const DOT_ROOM := 14.0

var _pack: PackDefinition
var _portrait := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_pack(pack: PackDefinition, portrait: bool) -> void:
	_pack = pack
	_portrait = portrait
	queue_redraw()


func _draw() -> void:
	if _pack == null:
		return
	if _portrait:
		_draw_tall()
	else:
		_draw_wide()


func _draw_wide() -> void:
	var palette := SandPalette.today()
	var width := SandText.title(self, _pack.display_name, NAME_AT, NAME_PX, palette.text)
	var counts_at := NAME_AT + Vector2(width + COUNTS_GAP, 0.0)
	SandText.line(self, _counts(), counts_at, COUNTS_PX, palette.soft)
	SandText.line(self, themes(_pack), THEMES_AT, THEMES_PX, palette.text)
	for row in 2:
		var at := ODDS_AT + Vector2(0.0, row * ODDS_STEP)
		_draw_odds(at, ODDS_WIDE, ODDS_LABEL, ODDS_PX, row == 1, palette.soft, palette.text)
	SandText.line(self, PITY, PITY_AT, PITY_PX.x, palette.text)
	var left_at := PITY_AT + Vector2(ODDS_WIDE, 0.0)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	SandText.line(self, PITY_LEFT % _left(), left_at, PITY_PX.y, palette.accent, right)
	_draw_heap(PITY_AT + Vector2(0.0, HEAP_DROP), ODDS_WIDE)


func _draw_tall() -> void:
	var palette := SandPalette.today()
	SandText.title(self, _pack.display_name, PORTRAIT_NAME_AT, PORTRAIT_NAME_PX, palette.text)
	SandText.line(self, _counts(), PORTRAIT_COUNTS_AT, PORTRAIT_PX, palette.soft)
	var at := PORTRAIT_THEMES_AT
	for row in SandText.lines(themes(_pack), PORTRAIT_PX, PORTRAIT_ROOM):
		SandText.line(self, row, at, PORTRAIT_PX, palette.text)
		at.y += PORTRAIT_LEADING
	SandText.line(self, PITY, PORTRAIT_PITY_AT, PORTRAIT_PX, palette.text)
	var left_at := PORTRAIT_PITY_AT + Vector2(0.0, PORTRAIT_PITY_DROP)
	SandText.line(self, PITY_LEFT % _left(), left_at, PORTRAIT_PITY_PX, palette.accent)
	_draw_heap(PORTRAIT_PITY_AT + Vector2(0.0, PORTRAIT_HEAP_DROP), PORTRAIT_HEAP_WIDE)
	for row in 2:
		_draw_odds(
			PORTRAIT_ODDS_AT + Vector2(0.0, row * PORTRAIT_ODDS_STEP),
			PORTRAIT_ODDS_WIDE,
			PORTRAIT_ODDS_LABEL,
			PORTRAIT_ODDS_PX,
			row == 1,
			palette.ink_soft,
			palette.ink
		)


## 帯1本。色ごとの長さが確率で、下に名前と数字を添える。
func _draw_odds(
	at: Vector2, wide: float, label: float, px: int, last: bool, quiet: Color, color: Color
) -> void:
	var count := _pack.cards_per_pack
	var words := LAST_SLOT % count if last else FIRST_SLOTS % (count - 1)
	var middle := at.y + BAR * 0.5 + px * SandSlab.BASELINE
	SandText.line(self, words, Vector2(at.x, middle), px, quiet)
	var bar := at.x + label
	# 縦は帯の頭から並べると右へはみ出すので、左の端から並べる。
	var key := at.x if _portrait else bar
	var lengths := _lengths(last, wide - label)
	for rarity: CardEnums.Rarity in lengths:
		var hue := RarityPaint.color(rarity)
		draw_rect(Rect2(bar, at.y, lengths[rarity] - BAR_GAP, BAR), hue)
		bar += lengths[rarity]
		var chance := percent_text(_pack.rate(rarity, last))
		var text := "%s %s" % [RarityPaint.rarity_name(rarity), chance]
		var foot := at.y + BAR
		var dot := Vector2(key + px * DOT, foot + px * DOT_DROP)
		UiKit.fill(get_canvas_item(), UiKit.ellipse(dot, Vector2.ONE * px * DOT), hue)
		key += DOT_ROOM
		SandText.line(self, text, Vector2(key, foot + px * KEY_DROP), px, color)
		key += SandText.width_of(text, px) + KEY_GAP


## レアリティごとの帯の長さ。細すぎて見えないぶんは、いちばん長い帯から分ける。
func _lengths(last: bool, room: float) -> Dictionary:
	var made := {}
	var longest := CardEnums.Rarity.COMMON
	var over := -room
	for rarity: CardEnums.Rarity in CardEnums.Rarity.values():
		var rate := _pack.rate(rarity, last)
		if rate <= 0.0:
			continue
		made[rarity] = maxf(room * rate, BAR_MIN + BAR_GAP)
		over += made[rarity]
		if not made.has(longest) or made[rarity] > made[longest]:
			longest = rarity
	made[longest] -= over
	return made


func _draw_heap(at: Vector2, wide: float) -> void:
	var gone := float(AccountService.pack_pity(_pack.id)) / float(maxi(_pack.pity_packs - 1, 1))
	SandMarks.heap(self, at, wide, gone, HEAP_TALL, SandPalette.today())


func _left() -> int:
	return PackDraw.packs_until_pity(_pack, AccountService.pack_pity(_pack.id))


func _counts() -> String:
	return COUNTS % [_pack.cards_per_pack, ShopCatalog.planned_cards(_pack.id)]


## 「五砂 静止 … 詠砂の刻」。公開済みのカードがあるテーマだけを並べる。
static func themes(pack: PackDefinition) -> String:
	var names := PackedStringArray()
	for set_id in pack.set_ids:
		var theme := CardSetLibrary.display_name(set_id)
		if theme.ends_with(THEME_TAIL) and not CardSetLibrary.card_ids(set_id).is_empty():
			names.append(theme.trim_suffix(THEME_TAIL))
	return "" if names.is_empty() else " ".join(names) + THEME_TAIL


## 0.035 → "3.5%"、0.2 → "20%"。
static func percent_text(rate: float) -> String:
	var value := snappedf(rate * 100.0, 0.1)
	if is_equal_approx(value, roundf(value)):
		return "%d%%" % roundi(value)
	return "%.1f%%" % value
