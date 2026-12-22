class_name CardMatchLogBlock
extends MarginContainer
## 対局ログの1ターンぶんの地層(GameDesign.md 9章「結果とログ」)。
## 見出し(ターン番号・誰の番・減ったHP)、種類の札つきの行、原因の下へ字下げした結果の行。
## 行のカード名のホバー・タップは `CardMatchLog` が `wire` で受け持つ。

const NAME_OPEN := "「"
const NAME_CLOSE := "」"

## 原因の行の下へ字下げして続ける種別。
const CONSEQUENCES := ["death", "damage", "heal"]
const GLYPHS := {
	"play": "出",
	"cast": "術",
	"flip": "反",
	"flip_right": "反",
	"attack": "攻",
	"death": "砕",
	"time_up": "時",
	"end": "決",
	"note": "・",
}

const NUMBER_FONT := 15
const WHO_FONT := 20
const LOSS_FONT := 22
const ACTION_FONT := 18
const RESULT_FONT := 15
## 1行に収まらない文は、読める小ささまで縮めてから折り返す。
const MIN_FIT := 0.76
const HEAD_HEIGHT := 28.0
const HEAD_BASELINE := 20.0
const BADGE_RADIUS := 13.0
const RESULT_BADGE_RADIUS := 12.5
const BADGE_CORNER := 3.0
const BADGE_FONT := 1.3
const NUMBER_BADGE_FONT := 1.25
const BASELINE := 0.36
const BADGE_GAP := 10
const INDENT := 30.0
const ROW_GAP := 4
## 区画の内側の余白。右はスクロールの棒のぶん広い。
const PAD_LEFT := 24
const PAD_RIGHT := 30
const PAD_TOP := 12
const PAD_BOTTOM := 14
const HEAL_DARKEN := 0.45
const COOL_LIGHTEN := 0.45
const FOE_LIGHTEN := 0.25

var _strata: SandStrata
var _warm := false
var _flipped := false
var _scale := 1.0
var _room := 0.0


## `turn` は {number, side, rows}。`names` は手番 → 「あなた」等。`warm` は明るい砂の側か。
## `wire(label, cards)` は行の `RichTextLabel` にカード名の操作をつなぐ。
func _init(
	turn: Dictionary,
	names: Dictionary,
	warm: bool,
	latest: bool,
	strata: SandStrata,
	width: float,
	scale_by: float,
	wire: Callable
) -> void:
	_strata = strata
	_warm = warm
	# 同じ側の番は1つおきに来るので、2つに1つを左右に返す。
	_flipped = int(turn["number"]) / 2 % 2 == 1
	_scale = scale_by
	_room = width - (PAD_LEFT + PAD_RIGHT + SandScroll.WIDTH) * _scale
	add_theme_constant_override("margin_left", int(PAD_LEFT * _scale))
	add_theme_constant_override("margin_right", int(PAD_RIGHT * _scale))
	add_theme_constant_override("margin_top", int(PAD_TOP * _scale))
	add_theme_constant_override("margin_bottom", int(PAD_BOTTOM * _scale))
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(ROW_GAP * _scale))
	add_child(column)
	column.add_child(_header(turn, names))
	var rows: Array = turn["rows"]
	if rows.is_empty() and latest:
		var idle := Label.new()
		idle.text = "まだ行動していない"
		idle.add_theme_font_size_override("font_size", _px(RESULT_FONT))
		idle.add_theme_color_override("font_color", _soft())
		column.add_child(idle)
	for entry: Dictionary in rows:
		column.add_child(_row(entry, wire))


func _draw() -> void:
	_strata.lay(self, size.y, _warm, _flipped)


func _px(font_size: int) -> int:
	return int(font_size * _scale)


func _strong() -> Color:
	var palette := SandPalette.today()
	return palette.ink if _warm else palette.text


func _soft() -> Color:
	var palette := SandPalette.today()
	return palette.ink_soft if _warm else palette.soft


## カード名。明るい砂の上では夜の色、冷えた砂の上では砂の明るい色。
func _name_color() -> Color:
	var palette := SandPalette.today()
	return palette.ink if _warm else palette.accent


func _header(turn: Dictionary, names: Dictionary) -> Control:
	var head := Control.new()
	head.custom_minimum_size.y = HEAD_HEIGHT * _scale
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var left: Array[SandLine.Piece] = []
	var number: int = turn["number"]
	if number > 0:
		left.append(SandLine.piece("ターン%d" % number, _px(NUMBER_FONT), _soft()))
		var who: String = names.get(turn["side"], "?")
		left.append(SandLine.piece("%sの番" % who, _px(WHO_FONT), _strong(), 10.0 * _scale))
	else:
		left.append(SandLine.piece("対局開始", _px(WHO_FONT), _strong()))
	head.add_child(_line(left, 0.0, HORIZONTAL_ALIGNMENT_LEFT))
	var losses := {}
	for entry: Dictionary in turn["rows"]:
		if entry["kind"] == "damage":
			losses[entry["side"]] = losses.get(entry["side"], 0) + int(entry["amount"])
	var right: Array[SandLine.Piece] = []
	for loser: int in losses:
		var before := 0.0 if right.is_empty() else 18.0 * _scale
		right.append(SandLine.piece(names.get(loser, "?"), _px(NUMBER_FONT), _soft(), before))
		right.append(SandLine.piece("−%d" % losses[loser], _px(LOSS_FONT), _strong(), 6.0 * _scale))
	head.add_child(_line(right, _room, HORIZONTAL_ALIGNMENT_RIGHT))
	return head


func _line(pieces: Array[SandLine.Piece], x: float, align: HorizontalAlignment) -> SandLine:
	var line := SandLine.new()
	line.align = align
	line.position = Vector2(x, HEAD_BASELINE * _scale)
	line.write(pieces)
	return line


func _row(entry: Dictionary, wire: Callable) -> Control:
	var result: bool = entry["kind"] in CONSEQUENCES
	var indent := INDENT * _scale if result else 0.0
	var radius := (RESULT_BADGE_RADIUS if result else BADGE_RADIUS) * _scale
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	var badge := Control.new()
	badge.custom_minimum_size = Vector2(indent + radius * 2.0 + BADGE_GAP * _scale, radius * 2.0)
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.draw.connect(_draw_badge.bind(badge, entry, Vector2(indent + radius, radius), radius))
	row.add_child(badge)
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.meta_underlined = false
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var wanted := _px(RESULT_FONT if result else ACTION_FONT)
	text.add_theme_font_size_override(
		"normal_font_size", _fit(entry["line"], wanted, _room - badge.custom_minimum_size.x)
	)
	var words := markup(entry["line"], entry["cards"], _name_color())
	text.text = "[color=#%s]%s[/color]" % [_soft().to_html(false), words]
	wire.call(text, entry["cards"])
	row.add_child(text)
	return row


static func _fit(text: String, px: int, room: float) -> int:
	var wide := TextGlyphs.ui_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return floori(px * clampf(room / maxf(wide, 1.0), MIN_FIT, 1.0))


## 行の先頭の種類の札。ダメージと回復は、体力と同じ丸に数字を載せる。
static func _draw_badge(badge: Control, entry: Dictionary, at: Vector2, radius: float) -> void:
	var palette := SandPalette.today()
	var kind: String = entry["kind"]
	if kind == "damage" or kind == "heal":
		var lost := kind == "damage"
		var color := SandPalette.health if lost else SandPalette.good.darkened(HEAL_DARKEN)
		SandMarks.disc(badge, at, radius - SandMarks.RIM * 0.5, color, palette.plate_low)
		var number := ("−%d" if lost else "+%d") % int(entry["amount"])
		_glyph(badge, number, at, int(radius * NUMBER_BADGE_FONT), Color.WHITE)
		return
	var tint := palette.accent
	match kind:
		"cast", "flip", "flip_right":
			tint = SandPalette.mana.lightened(COOL_LIGHTEN)
		"attack":
			tint = SandPalette.foe.lightened(FOE_LIGHTEN)
		"death", "note":
			tint = palette.soft
	var plate := Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
	UiKit.fill(badge.get_canvas_item(), UiKit.rr(plate, BADGE_CORNER), palette.plate_low)
	_glyph(badge, GLYPHS.get(kind, GLYPHS["note"]), at, int(radius * BADGE_FONT), tint)


static func _glyph(canvas: Control, text: String, at: Vector2, px: int, color: Color) -> void:
	var font := TextGlyphs.ui_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var start := at + Vector2(-wide * 0.5, px * BASELINE)
	canvas.draw_string(font, start, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## 「」で囲んだカード名を、出現順に `cards` と対応させて色付きのリンクにする。
## 控えより多い「」(カード以外の引用)は色を付けずにそのまま出す。
static func markup(line: String, cards: Array, name_color: Color) -> String:
	var out := ""
	var rest := line
	var index := 0
	while index < cards.size():
		var open := rest.find(NAME_OPEN)
		var close := rest.find(NAME_CLOSE, open + 1)
		if open < 0 or close < 0:
			break
		var card_name := rest.substr(open, close - open + 1)
		out += _escape(rest.left(open))
		out += (
			"[url=%d][color=#%s]%s[/color][/url]"
			% [index, name_color.to_html(false), _escape(card_name)]
		)
		rest = rest.substr(close + 1)
		index += 1
	return out + _escape(rest)


static func _escape(text: String) -> String:
	return text.replace("[", "[lb]")
