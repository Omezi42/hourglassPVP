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
## 駒の下の文字を大きくしたとき(`label_scale`)、倍率1増えるごとに名前・キーワードの行を下げる量。
const LABEL_NAME_DROP := 30.0
const LABEL_NOTE_DROP := 52.0
const NAME_FONT_SIZE := 14
const NOTE_FONT_SIZE := 12
const NAME_BOTTOM_GAP := 18.0
const NOTE_BOTTOM_GAP := 3.0


## 場の駒の下の名前とキーワード。文字を大きくしたぶんは駒の下へはみ出させる
## (上へ寄せると攻撃力・体力のバッジに重なる)。
static func board_labels(view: CardView, tint: Color) -> void:
	var name_size := roundi(NAME_FONT_SIZE * view.label_scale)
	centered(view, view.card.display_name, name_size, name_baseline(view), UiPalette.IVORY * tint)
	var note := CardViewPaint.keyword_text(view)
	if note.is_empty() or view.keywords_hidden:
		return
	var baseline := view.size.y - NOTE_BOTTOM_GAP + (view.label_scale - 1.0) * LABEL_NOTE_DROP
	_note(view, note, baseline, UiPalette.GOLD * tint)


static func name_baseline(view: CardView) -> float:
	return view.size.y - NAME_BOTTOM_GAP + (view.label_scale - 1.0) * LABEL_NAME_DROP


## 名前の行の下端(駒ローカル)。
static func name_row_bottom(view: CardView) -> float:
	return name_baseline(view) + view._font.get_descent(roundi(NAME_FONT_SIZE * view.label_scale))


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
	if words.size() < 2 or _fitted_size(view, note, start, lowest) > 0:
		centered(view, note, start, baseline, color)
		return
	var half := ceili(words.size() * 0.5)
	var fold_size := roundi(FOLD_FONT_SIZE * view.label_scale)
	centered(view, " ".join(words.slice(0, half)), fold_size, baseline, color)
	var pitch := fold_size * FOLD_LINE_PITCH
	centered(view, " ".join(words.slice(half)), fold_size, baseline + pitch, color)


## 幅に収まる最大の字の大きさ。`lowest` まで下げても収まらなければ 0。
static func _fitted_size(view: CardView, text: String, font_size: int, lowest: int) -> int:
	var font: Font = view._font
	var limit := view.size.x - TEXT_MARGIN * 2.0
	while font_size >= lowest:
		if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x <= limit:
			return font_size
		font_size -= 1
	return 0
