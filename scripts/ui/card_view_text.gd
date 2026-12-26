class_name CardViewText
extends RefCounted
## 場の駒の下の文字(名前と、場の一言)。場の一言は1行に入らなければ2段に折る。
## 読める大きさで入らなければ、入るところまで書いて「…」で終える。
## 状態(`label_scale` / `note_hidden`)は `CardView` に残し、ここは描画だけを持つ。

const MIN_FONT_SIZE := 9
## 場の一言の字の大きさ(横・縦)と、2段に折ったときの段の送り。
const NOTE_FONT_SIZE := Vector2(13.5, 13.0)
const NOTE_LINE_PITCH := 1.12
## 場の一言をここまでは縮めてよい大きさ(横・縦)。
const NOTE_LEAST := Vector2(12.5, 9.0)
## 足元からの距離は字の大きさから決まる。
const NAME_FONT_SIZE := 15
const NAME_GAP := 10.0
const NOTE_PITCH := 1.12


## 場の駒の下の名前と場の一言。立っている砂の面に合わせた色で書く。
static func board_labels(view: CardView, tint: Color) -> void:
	var under := view.ground if view.ground != null else SandGround.loose()
	_name(view, under.text * tint)
	if view.note_hidden or view.shown == null:
		return
	var note := _fitted(view)
	if not note.is_empty():
		_note(view, note, under.text_soft * tint)


static func name_baseline(view: CardView) -> float:
	return CardView.FOOT_Y + NAME_GAP + NAME_FONT_SIZE * view.label_scale


static func note_baseline(view: CardView) -> float:
	return name_baseline(view) + NAME_FONT_SIZE * view.label_scale * NOTE_PITCH


## 名前の行の下端(枠の中の高さ)。
static func name_row_bottom(view: CardView) -> float:
	return name_baseline(view) + view._font.get_descent(roundi(NAME_FONT_SIZE * view.label_scale))


## 名前と場の一言の下端(枠の中の高さ)。
static func labels_bottom(view: CardView) -> float:
	var note := _fitted(view) if view.shown != null else ""
	if note.is_empty():
		return name_row_bottom(view)
	return (
		name_row_bottom(view)
		+ _rows(view, note).size() * NAME_FONT_SIZE * view.label_scale * NOTE_PITCH
	)


## 名前の行の半分の幅と字の大きさ。
static func name_row_half(view: CardView) -> float:
	var px := name_font(view)
	return _width(view, _title(view), px) * 0.5


static func name_font(view: CardView) -> int:
	var px := roundi(NAME_FONT_SIZE * view.label_scale)
	while _width(view, _title(view), px) > view.label_room:
		if px <= MIN_FONT_SIZE:
			break
		px -= 1
	return px


static func _title(view: CardView) -> String:
	return view.caption if not view.caption.is_empty() else view.card.display_name


static func _name(view: CardView, color: Color) -> void:
	var text := _title(view)
	var px := name_font(view)
	var left := view.size.x * 0.5 - name_row_half(view)
	var baseline := name_baseline(view)
	_write(view, text, Vector2(left, baseline), px, color)


static func _write(view: CardView, text: String, at: Vector2, px: int, color: Color) -> void:
	view.draw_string(
		view._font,
		at,
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		color,
		TextServer.JUSTIFICATION_NONE,
		TextServer.DIRECTION_AUTO,
		TextServer.ORIENTATION_HORIZONTAL,
		view.sharpness()
	)


static func _width(view: CardView, text: String, px: int) -> float:
	return view._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


static func _note_font(view: CardView, sizes := NOTE_FONT_SIZE) -> int:
	var size_px := sizes.y if CardMatchLayout.current().portrait else sizes.x
	return roundi(size_px * view.label_scale)


## 読める大きさで入る場の一言。入らなければ、器と名前から分からないものから順に残す。
static func _fitted(view: CardView) -> String:
	var words := CardWords.standing_words(view.shown)
	var whole := CardWords.joined(words)
	if _fits(view, whole):
		return whole
	var by_need := words.keys()
	by_need.sort_custom(func(a: String, b: String) -> bool: return words[a] < words[b])
	var is_shown := func(word: String) -> bool: return words[word] == CardWords.Keep.SHOWN
	var kept := [by_need[0]]
	for word: String in by_need.slice(1):
		if not is_shown.call(word) and _fits(view, CardWords.joined(words, kept + [word])):
			kept.append(word)
	# 守護と硝子は、片方だけ書くともう片方が無いように読めるので、まとめて残すか外す。
	var all := kept + by_need.filter(is_shown)
	return CardWords.joined(words, all if _fits(view, CardWords.joined(words, all)) else kept)


static func _fits(view: CardView, note: String) -> bool:
	var least := _note_font(view, NOTE_LEAST)
	for line in _rows(view, note):
		if _width(view, line, least) > view.label_room:
			return false
	return true


## 縮めずに1行へ入ればそのまま、入らなければ2段。
static func _rows(view: CardView, note: String) -> PackedStringArray:
	var line := CardWords.plain(note)
	if _width(view, line, _note_font(view)) <= view.label_room:
		return PackedStringArray([line])
	return CardFaceType.two_rows(note)


static func _note(view: CardView, note: String, color: Color) -> void:
	var lines := _rows(view, note)
	var px := _note_font(view)
	for line in lines:
		while px > MIN_FONT_SIZE and _width(view, line, px) > view.label_room:
			px -= 1
	var baseline := note_baseline(view)
	for line in lines:
		var left := (view.size.x - _width(view, line, px)) * 0.5
		_write(view, line, Vector2(left, baseline), px, color)
		baseline += px * NOTE_LINE_PITCH
