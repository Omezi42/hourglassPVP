class_name CardFaceType
extends RefCounted
## 札の文の組み方(GameDesign.md 6章「札での書き方」)。文節での折り返しと、数字だけ一回り大きい行。
## 幅は「字の大きさ1に対する比」で測り、札の大きさが変わっても同じ所で折れるようにする。

const MEASURE_PX := 64
const BIG_DIGIT := 1.34
const DIGITS := "0123456789+-"
## 行の頭に置かない字。
const NO_HEAD := "。、)」ーっょゅゃァィぁぃ!?+"
## 折る幅を試す細かさ。
const WRAP_STEPS := 20
const SMALLEST_PX := 6


static func width(text: String) -> float:
	var total := 0.0
	for run in _runs(text):
		total += _run_width(run) * (BIG_DIGIT if _digit(run[0]) else 1.0)
	return total


## `CardWords.FOLD` があれば文節の切れ目だけで、無ければ字の幅で折る。
static func wrap(text: String, room: float) -> PackedStringArray:
	if CardWords.FOLD in text:
		return _wrap_phrases(text.split(CardWords.FOLD), room)
	return _wrap_letters(text, room)


## 行の数を増やさない範囲で、いちばん長い行が最も短くなる折り方を選ぶ。
static func _wrap_phrases(parts: PackedStringArray, room: float) -> PackedStringArray:
	var best := PackedStringArray()
	for step in range(WRAP_STEPS, 0, -1):
		var lines := _pack(parts, room * step / WRAP_STEPS)
		if not best.is_empty() and lines.size() > best.size():
			break
		best = lines
	return best


static func _pack(parts: PackedStringArray, goal: float) -> PackedStringArray:
	var lines := PackedStringArray()
	var line := ""
	for part in parts:
		if not line.is_empty() and width(line + part) > goal:
			lines.append(line)
			line = ""
		line += part
	lines.append(line)
	return lines


## 行の長さがそろうように折る(最後の行に1〜2字だけ残さない)。
static func _wrap_letters(text: String, room: float) -> PackedStringArray:
	var whole := width(text)
	var goal := minf(whole / maxi(ceili(whole / room), 1) + 0.9, room)
	var lines := PackedStringArray()
	var line := ""
	for letter in text:
		var over := not line.is_empty() and width(line + letter) > goal
		if over and not letter in NO_HEAD and not (_digit(letter) and _digit(line[-1])):
			lines.append(line)
			line = ""
		line += letter
	if not line.is_empty():
		lines.append(line)
	return lines


## 1行を中央ぞろえで描く。数字は一回り大きい。`at` は行の中央の足元。
static func row(canvas: CanvasItem, text: String, px: float, at: Vector2, color: Color) -> void:
	var x := at.x - width(text) * px * 0.5
	var font := TextGlyphs.ui_font()
	for run in _runs(text):
		var size_px := roundi(px * (BIG_DIGIT if _digit(run[0]) else 1.0))
		canvas.draw_string(
			font, Vector2(x, at.y), run, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, color
		)
		x += _run_width(run) * size_px


## 1行を中央ぞろえで、数字も同じ大きさで描く。`room` に収まらなければ字を縮める。
static func line(
	canvas: CanvasItem, text: String, px: float, at: Vector2, color: Color, room: float
) -> void:
	var wide := _run_width(text)
	var size_px := maxi(floori(minf(px, room / maxf(wide, 1.0))), SMALLEST_PX)
	canvas.draw_string(
		TextGlyphs.ui_font(),
		at - Vector2(wide * size_px * 0.5, 0.0),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		size_px,
		color
	)


## 字の大きさ1あたりの幅。
static func plain_width(text: String) -> float:
	return _run_width(text)


static func _run_width(text: String) -> float:
	var font := TextGlyphs.ui_font()
	var size := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, MEASURE_PX)
	return size.x / MEASURE_PX


static func _runs(text: String) -> PackedStringArray:
	var found := PackedStringArray()
	for letter in text:
		if found.is_empty() or _digit(found[-1][0]) != _digit(letter):
			found.append(letter)
		else:
			found[-1] += letter
	return found


static func _digit(letter: String) -> bool:
	return letter in DIGITS
