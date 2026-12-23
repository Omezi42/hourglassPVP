class_name CardViewText
extends RefCounted
## 場の駒の下の文字(名前と、場の一言)。幅に収まるまで字を縮め、場の一言は縦では2段に折る。
## 状態(`label_scale` / `note_hidden`)は `CardView` に残し、ここは描画だけを持つ。

const MIN_FONT_SIZE := 9
## 場の一言の字の大きさ(横・縦)と、2段に折ったときの段の送り。
const NOTE_FONT_SIZE := Vector2(13.5, 13.0)
const NOTE_LINE_PITCH := 1.12
## 足元からの距離は字の大きさから決まる。
const NAME_FONT_SIZE := 15
const NAME_GAP := 13.0
const NOTE_PITCH := 1.12
## 名前の左の紋章。字の大きさに対する半径と、名前とのあき。
const SEAL_RADIUS := 0.60
const SEAL_GAP := 0.30
const NAME_LEAD := SEAL_RADIUS * 2.0 + SEAL_GAP


## 場の駒の下の名前と場の一言。立っている砂の面に合わせた色で書く。
static func board_labels(view: CardView, tint: Color) -> void:
	var under := view.ground if view.ground != null else SandGround.loose()
	_name(view, under.text * tint)
	if view.note_hidden or view.unit == null:
		return
	var note := CardWords.standing(view.unit)
	if not note.is_empty():
		_note(view, note, under.text_soft * tint)


static func name_baseline(view: CardView) -> float:
	return CardView.FOOT_Y + NAME_GAP + NAME_FONT_SIZE * view.label_scale


static func note_baseline(view: CardView) -> float:
	return name_baseline(view) + NAME_FONT_SIZE * view.label_scale * NOTE_PITCH


## 名前の行の下端(枠の中の高さ)。
static func name_row_bottom(view: CardView) -> float:
	return name_baseline(view) + view._font.get_descent(roundi(NAME_FONT_SIZE * view.label_scale))


## 名前の行の半分の幅(紋章を含む)と字の大きさ。
static func name_row_half(view: CardView) -> float:
	var px := name_font(view)
	return (_width(view, view.card.display_name, px) + px * NAME_LEAD) * 0.5


static func name_font(view: CardView) -> int:
	var px := roundi(NAME_FONT_SIZE * view.label_scale)
	while _width(view, view.card.display_name, px) + px * NAME_LEAD > view.label_room:
		if px <= MIN_FONT_SIZE:
			break
		px -= 1
	return px


## 紋章と名前。**どのカードかは、この印と名前で見分ける**(GameDesign.md 9章)。
## 幅に収まらない長い名前は、紋章ごと縮める。
static func _name(view: CardView, color: Color) -> void:
	var text := view.card.display_name
	var px := name_font(view)
	var left := view.size.x * 0.5 - name_row_half(view)
	var baseline := name_baseline(view)
	var seal_at := Vector2(left + px * SEAL_RADIUS, baseline - px * 0.36)
	SandMarks.seal(view, seal_at, px * SEAL_RADIUS, view.card)
	view.draw_string(
		view._font,
		Vector2(left + px * NAME_LEAD, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		px,
		color
	)


static func _width(view: CardView, text: String, px: int) -> float:
	return view._font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


## 場の一言。縦では空白のところで2段に折る(1行に収めると縮んで読めないため)。
static func _note(view: CardView, note: String, color: Color) -> void:
	var portrait := CardMatchLayout.current().portrait
	var lines := note.split(" ") if portrait else PackedStringArray([note])
	var px := roundi((NOTE_FONT_SIZE.y if portrait else NOTE_FONT_SIZE.x) * view.label_scale)
	for line in lines:
		while px > MIN_FONT_SIZE and _width(view, line, px) > view.label_room:
			px -= 1
	var baseline := note_baseline(view)
	for line in lines:
		var left := (view.size.x - _width(view, line, px)) * 0.5
		view.draw_string(
			view._font, Vector2(left, baseline), line, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color
		)
		baseline += px * NOTE_LINE_PITCH
