class_name CardViewText
extends RefCounted
## 駒・札の文字の描画(名前・キーワードの行)。幅に収まるまで字を縮め、キーワードは2段に折る。
## 状態(`label_scale` / `keywords_hidden`)は `CardView` に残し、ここは描画だけを持つ。

## 文字を描くときに空ける左右の余白と、縮められる下限のフォントサイズ。
const TEXT_MARGIN := 5.0
const MIN_FONT_SIZE := 9
## キーワードが1行で字の下限を割るときの2段折り(段の字の大きさ・段の送りの倍率)。
const FOLD_FONT_SIZE := 10
const FOLD_LINE_PITCH := 1.15
## 駒の下の名前とキーワード。足元からの距離は字の大きさから決まる。
const NAME_FONT_SIZE := 15
const NOTE_FONT_SIZE := 12
const NAME_GAP := 13.0
const NOTE_PITCH := 1.12
## 名前の左の紋章。字の大きさに対する半径と、名前とのあき。
const SEAL_RADIUS := 0.60
const SEAL_GAP := 0.30
const NAME_LEAD := SEAL_RADIUS * 2.0 + SEAL_GAP


## 場の駒の下の名前とキーワード。立っている砂の面に合わせた色で書く。
static func board_labels(view: CardView, tint: Color) -> void:
	var under := view.ground if view.ground != null else SandGround.loose()
	_name(view, under.text * tint)
	var note := CardViewPaint.keyword_text(view)
	if not note.is_empty() and not view.keywords_hidden:
		_note(view, note, note_baseline(view), under.text_soft * tint)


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


## カードの幅に収まらない文字列は、収まるまでフォントを縮めて描く。
## 語にしないキーワードは短い言い換えとはいえ語より長く、カードの幅は118pxしかないため。
static func centered(
	view: CardView,
	text: String,
	font_size: int,
	baseline: float,
	color: Color,
	limit_override := -1.0
) -> void:
	var font: Font = view._font
	var limit := limit_override if limit_override > 0.0 else view.size.x - TEXT_MARGIN * 2.0
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	while width > limit and font_size > MIN_FONT_SIZE:
		font_size -= 1
		width = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	view.draw_string(
		font,
		Vector2((view.size.x - width) * 0.5, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		font_size,
		color
	)


## キーワードの行。字の下限(縦は倍率を掛ける)を割るときは、語の境目で2段に折る。
static func _note(view: CardView, note: String, baseline: float, color: Color) -> void:
	var start := roundi(NOTE_FONT_SIZE * view.label_scale)
	var lowest := roundi(MIN_FONT_SIZE * view.label_scale)
	var words := note.split(" ")
	var room := view.label_room
	if words.size() < 2 or _fitted_size(view, note, start, lowest) > 0:
		centered(view, note, start, baseline, color, room)
		return
	var half := ceili(words.size() * 0.5)
	var fold_size := roundi(FOLD_FONT_SIZE * view.label_scale)
	centered(view, " ".join(words.slice(0, half)), fold_size, baseline, color, room)
	var pitch := fold_size * FOLD_LINE_PITCH
	centered(view, " ".join(words.slice(half)), fold_size, baseline + pitch, color, room)


## 幅に収まる最大の字の大きさ。`lowest` まで下げても収まらなければ 0。
static func _fitted_size(view: CardView, text: String, font_size: int, lowest: int) -> int:
	while font_size >= lowest:
		if _width(view, text, font_size) <= view.label_room:
			return font_size
		font_size -= 1
	return 0
