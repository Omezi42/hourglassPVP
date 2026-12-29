class_name RankStars
extends Control
## 結果の画面で、器の横に出す段位と★(GameDesign.md 28章「段位が変わったとき」)。
## 得た★は1つずつ灯り、失った★は消える。プラチナはレートの数字が動く。原点は段位名の左端、足元の線。
## 縦は器の横に幅が無いので、1行に並べて原点へ中央を揃える(`in_row`)。

const PROMOTED := "%sへ昇格"
const RATING := "レート %d"
const DELTA := "%+d"
const STAR := 0.8
const POP := 0.35
const STAR_SECONDS := 0.24
const RATING_SECONDS := 0.45
const ROW := 1.75
const GAP := 0.8

var px := 20
var in_row := false
var _change: RankChange
## いま灯っている★の数(途中は小数)。プラチナはレート。
var _shown := 0.0


func _init(change: RankChange, font_px: int) -> void:
	_change = change
	px = font_px
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shown = _to()


func play(tween: Tween, at: float) -> void:
	var from := _from()
	var to := _to()
	_show(from)
	if is_equal_approx(from, to):
		return
	var seconds := RATING_SECONDS if _platinum() else STAR_SECONDS * absf(to - from)
	tween.tween_method(_show, from, to, seconds).set_delay(at)
	if _platinum() or to < from:
		return
	for i in int(to - from):
		var sound := SoundBank.play.bind(SoundBank.Sfx.STAR)
		tween.tween_callback(sound).set_delay(at + STAR_SECONDS * i)


func _platinum() -> bool:
	return _change.before.tier == RankRules.PLATINUM_KEY


func _from() -> float:
	return float(_change.before.rating if _platinum() else _change.before.stars)


func _to() -> float:
	return float(_change.after.rating if _platinum() else _change.stars_after())


func _show(value: float) -> void:
	_shown = value
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var label := _change.before.label()
	var star_wide := _change.before.stars_width(px * STAR) + px * STAR * 2.0
	var middle := RATING % roundi(_shown)
	var tail := _tail()
	if _platinum():
		star_wide = SandText.width_of(middle, px)
	var steps: Array[Vector2] = [Vector2(0.0, px * ROW), Vector2(0.0, px * ROW)]
	var at := Vector2.ZERO
	if in_row:
		steps[0] = Vector2(SandText.width_of(label, px) + px * GAP, 0.0)
		steps[1] = Vector2(star_wide + px * GAP, 0.0)
		at.x = -(steps[0].x + steps[1].x + SandText.width_of(tail, px)) * 0.5
	SandText.line(self, label, at, px, palette.text)
	at += steps[0]
	if _platinum():
		SandText.line(self, middle, at, px, palette.accent)
	else:
		_draw_stars(at + Vector2(px * STAR, -px * SandWord.BASELINE), palette)
	at += steps[1]
	SandText.line(self, tail, at, px, palette.accent if _change.promoted() else palette.soft)


## 昇格・レートの増減・次の段位まで のどれか。
func _tail() -> String:
	if _change.promoted():
		return PROMOTED % _change.after.label()
	if _platinum():
		return DELTA % (_change.after.rating - _change.before.rating)
	return _change.after.next_line()


func _draw_stars(at: Vector2, palette: SandPalette) -> void:
	for i in RankRules.star_requirement(_change.before.tier):
		var lit := clampf(_shown - i, 0.0, 1.0)
		var radius := px * STAR * (1.0 + POP * sin(PI * lit))
		var points := RankMedal.star_points(
			at + Vector2(px * STAR * RankStanding.STAR_GAP * i, 0.0), radius
		)
		var color := Color(palette.text, RankStanding.EMPTY_ALPHA).lerp(palette.accent, lit)
		ShapePaint.colored_polygon(get_canvas_item(), points, color)
