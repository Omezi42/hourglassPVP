class_name SandText
extends RefCounted
## 空・板・砂へ直に書く字(Architecture.md 10.24節)。`_draw()` の中から使う。`at` は足元の線の上の点。
## 戻り値はどれも書いた幅。

const MIN_PX := 12
const CHEVRON_WIDTH := 0.3
const CHEVRON_WIDTH_MIN := 2.0
## 折り返しで、行の頭に置かない字。
const NO_HEAD := "、。・」』)）!?！？ー〜ぁぃぅぇぉっゃゅょァィゥェォッャュョ"
## 必ずその後ろで折ってよい字。
const ALWAYS_TAIL := "、。!?！？を"
## 折ってよい所の間が、行の幅のこの割合より短くなるなら、字の途中でも折る。
const SHORTEST_ROW := 0.6
## 縦書きで、右上へ寄せて書く小さな仮名。
const SMALL_KANA := "ァィゥェォッャュョヮぁぃぅぇぉっゃゅょゎ"
const SMALL_KANA_SHIFT := Vector2(0.10, -0.10)
## 1行の中で、添える語の前に空ける幅(字の大きさに対する比)。
const TAIL_GAP := 1.0
## 縦書きで、横倒しにする記号。
const LYING_TURNED := "ー-〜"
## 字の背の高さ(大きさに対する比)。
const TALL := 0.8

## 検査用。書いた字の (item, 字, 矩形, 大きさ) を受け取る(`tools/tests/sand_audit.gd`)。
static var listener := Callable()


static func line(
	item: CanvasItem,
	text: String,
	at: Vector2,
	px: int,
	color: Color,
	align := HORIZONTAL_ALIGNMENT_LEFT,
	room := INF
) -> float:
	var font := TextGlyphs.ui_font()
	var fitted := fit(text, px, room)
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted).x
	item.draw_string(
		font, at - _shift(width, align), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fitted, color
	)
	_tell(item, text, at - _shift(width, align), width, fitted)
	return width


## 見出しの明朝。
static func title(
	item: CanvasItem,
	text: String,
	at: Vector2,
	px: int,
	color: Color,
	tracking := 0.0,
	align := HORIZONTAL_ALIGNMENT_LEFT
) -> float:
	var font := title_font(text)
	var width := title_width(text, px, tracking)
	var pen := at - _shift(width, align)
	_tell(item, text, pen, width, px)
	for i in text.length():
		var glyph := text[i]
		item.draw_string(font, pen, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
		pen.x += font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + tracking
	return width


static func title_font(text: String) -> Font:
	return UiFonts.display_font_for(text, TextGlyphs.ui_font())


static func title_width(text: String, px: int, tracking := 0.0) -> float:
	var font := title_font(text)
	var width := tracking * maxi(text.length() - 1, 0)
	for i in text.length():
		width += font.get_string_size(text[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	return width


static func width_of(text: String, px: int) -> float:
	return TextGlyphs.ui_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## 幅へ収まる字の大きさ。
static func fit(text: String, px: int, room: float) -> int:
	var width := width_of(text, px)
	if width <= room:
		return px
	return maxi(floori(px * room / width), MIN_PX)


## 空白で折って、幅へ収まる行に分ける。区切りの無い長い語は折らない。
static func lines(text: String, px: int, room: float) -> PackedStringArray:
	var made := PackedStringArray()
	var row := ""
	for word in text.split(" ", false):
		var joined := word if row.is_empty() else row + " " + word
		if not row.is_empty() and width_of(joined, px) > room:
			made.append(row)
			row = word
		else:
			row = joined
	if not row.is_empty():
		made.append(row)
	return made


## 添える語 `tail` を `text` の右へ置くときの、`text` の左端からの位置。右に入らなければ負(次の行へ置く)。
static func tail_x(text: String, tail: String, px: int, room: float) -> float:
	var x := width_of(text, px) + px * TAIL_GAP
	return x if x + width_of(tail, px) <= room else -1.0


## 文を幅へ収まる行に分ける。区切り(、。)か「を」、ひらがなの後の漢字・カタカナ・数字の前で折り、
## 最後の行だけが短く残らないよう、行の数を増やさない範囲で行の長さをそろえる。
static func paragraph(text: String, px: int, room: float) -> PackedStringArray:
	var made := _wrapped(text, px, room)
	var narrow := room
	while made.size() > 1:
		narrow -= px
		var tighter := _wrapped(text, px, narrow)
		if tighter.size() > made.size():
			break
		made = tighter
	if cuts_word(made):
		# 行の長さがそろうことより、語が途中で切れないことを取る。
		var whole := _wrapped(text, px, room, 0.0)
		if whole.size() == made.size() and not cuts_word(whole):
			return whole
	return made


## 文を折った、先頭の `limit` 行。長い文の書き出しだけを出すときに使う(行の長さはそろえない)。
static func head_rows(text: String, px: int, room: float, limit: int) -> PackedStringArray:
	return _wrapped(text, px, room).slice(0, limit)


## 語の途中で折れているか。
static func cuts_word(rows: PackedStringArray) -> bool:
	for i in range(1, rows.size()):
		if not _may_break(rows[i - 1][-1], rows[i][0]):
			return true
	return false


static func _wrapped(
	text: String, px: int, room: float, shortest := SHORTEST_ROW
) -> PackedStringArray:
	var made := PackedStringArray()
	var row := ""
	var cut := 0
	for i in text.length():
		var glyph := text[i]
		if not row.is_empty() and _may_break(row[row.length() - 1], glyph):
			cut = row.length()
		if width_of(row + glyph, px) > room and glyph not in NO_HEAD:
			if cut == 0 or width_of(row.left(cut), px) < room * shortest:
				cut = row.length()
			made.append(row.left(cut))
			row = row.substr(cut)
			cut = 0
		row += glyph
	if not row.is_empty():
		made.append(row)
	return made


static func _may_break(before: String, after: String) -> bool:
	if after in NO_HEAD:
		return false
	return before in ALWAYS_TAIL or (_is_hiragana(before) and not _is_hiragana(after))


static func _is_hiragana(glyph: String) -> bool:
	return glyph >= "ぁ" and glyph <= "ん"


## 縦書き。`at` は1字目の上端の中央。戻り値は書いた高さ。
static func upright(
	item: CanvasItem, text: String, at: Vector2, px: int, color: Color, tracking: float
) -> float:
	var font := TextGlyphs.ui_font()
	var rise := (font.get_ascent(px) - font.get_descent(px)) * 0.5
	var y := at.y
	for i in text.length():
		var glyph := text[i]
		var width := font.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		if glyph in LYING_TURNED:
			item.draw_set_transform(Vector2(at.x, y + px * 0.5), PI * 0.5, Vector2(1.0, -1.0))
			item.draw_string(
				font, Vector2(-width * 0.5, rise), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color
			)
			item.draw_set_transform_matrix(Transform2D.IDENTITY)
		else:
			var nudge := SMALL_KANA_SHIFT * px if glyph in SMALL_KANA else Vector2.ZERO
			var pen := Vector2(at.x - width * 0.5, y + px * 0.5 + rise) + nudge
			item.draw_string(font, pen, glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
		y += px + tracking
	return y - at.y - tracking


## 「開く」「戻る」の印。`dir` は 1 で右、-1 で左を向く。
static func chevron(item: CanvasItem, at: Vector2, half: float, color: Color, dir := 1.0) -> void:
	var points := PackedVector2Array(
		[
			at + Vector2(-half * 0.5 * dir, -half),
			at + Vector2(half * 0.5 * dir, 0.0),
			at + Vector2(-half * 0.5 * dir, half),
		]
	)
	var width := maxf(CHEVRON_WIDTH_MIN, half * CHEVRON_WIDTH)
	ShapePaint.polyline(item.get_canvas_item(), points, color, width, true)


static func _tell(item: CanvasItem, text: String, at: Vector2, width: float, px: int) -> void:
	if listener.is_valid() and not text.is_empty():
		listener.call(
			item, text, Rect2(at - Vector2(0.0, px * TALL), Vector2(width, px * TALL)), px
		)


static func _shift(width: float, align: HorizontalAlignment) -> Vector2:
	match align:
		HORIZONTAL_ALIGNMENT_CENTER:
			return Vector2(width * 0.5, 0.0)
		HORIZONTAL_ALIGNMENT_RIGHT:
			return Vector2(width, 0.0)
	return Vector2.ZERO
