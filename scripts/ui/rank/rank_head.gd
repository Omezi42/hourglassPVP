class_name RankHead
extends Control
## 空に出す自分の段位(GameDesign.md 28章「ランク画面」)。日の中に徽章、右に段位名・★・次の段位まで。
## 昇格の場面(`rise`)では日の下の中央に大きく出し、日が砂で満ちて徽章が替わる(`fill()` → `swap()`)。

const FILL: Shader = preload("res://resources/shaders/sand/disc_fill.gdshader")
const STREAK_FROM := 2
const STREAK := "%d連勝中"
const BONUS := "次の勝ちで★+%d"
const POP := 1.14
const SWAP_SECONDS := 0.24
const DRAIN_SECONDS := 0.34

var _plan := Plan.new()
var _rise := false
var _standing := RankStanding.new()
var _sand := ColorRect.new()
var _paint := ShaderMaterial.new()
var _medal := PaintedShape.new(_paint_medal)
var _words := PaintedShape.new(_paint_words)


## 横と縦の座標の組。字の位置は日の中心から、足元の線で持つ。
class Plan:
	extends RefCounted
	var medal := 66.0
	var name_at := Vector2(136.0, -18.0)
	var name_px := 46
	## 名前の右に続ける★。`stars_below` なら名前の下の行。
	var stars_gap := Vector2(34.0, -16.0)
	var stars_below := false
	var star := 16.0
	var next_y := 22.0
	var next_px := 19
	var note_y := 52.0
	var note_px := 16
	var note_gap := 18.0
	## 連勝とシーズンの残りを2行に分ける高さ。0 なら1行に続ける。
	var note_pitch := 0.0
	## 昇格の場面。全部を中央に揃え、連勝とシーズンの残りは出さない。
	var centered := false


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.medal = 74.0
	plan.name_at = Vector2(150.0, -18.0)
	plan.name_px = 48
	plan.stars_gap = Vector2(16.0, 34.0)
	plan.stars_below = true
	plan.next_y = 70.0
	plan.next_px = 24
	plan.note_y = 106.0
	plan.note_px = 21
	plan.note_gap = 20.0
	plan.note_pitch = 32.0
	return plan


static func _rise_plan(portrait: bool) -> Plan:
	var plan := Plan.new()
	plan.centered = true
	plan.stars_below = true
	plan.medal = 84.0
	plan.name_at = Vector2(0.0, 214.0)
	plan.name_px = 76
	plan.stars_gap = Vector2(0.0, 38.0)
	plan.star = 18.0
	plan.next_y = 296.0
	plan.next_px = 21
	if portrait:
		plan.medal = 116.0
		plan.name_at = Vector2(0.0, 306.0)
		plan.name_px = 92
		plan.stars_gap = Vector2(0.0, 54.0)
		plan.star = 24.0
		plan.next_y = 424.0
		plan.next_px = 28
	return plan


func _init(rise := false) -> void:
	_rise = rise
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_paint.shader = FILL
	_sand.material = _paint
	_sand.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sand.visible = false
	for part: CanvasItem in [_sand, _medal, _words]:
		add_child(part)


## 原点を日の中心へ置く。
func compose(portrait: bool) -> void:
	if _rise:
		_plan = _rise_plan(portrait)
	else:
		_plan = _portrait_plan() if portrait else Plan.new()
	var pose := RankSlope.RISE_POSE if _rise else RankSlope.POSE
	position = SandLand.disc_of(pose)
	var radius := SandLand.disc_radius_of(pose)
	_sand.position = -Vector2.ONE * radius
	_sand.size = Vector2.ONE * radius * 2.0
	var palette := SandPalette.today()
	_paint.set_shader_parameter("lit", palette.sand_hi)
	_paint.set_shader_parameter("deep", palette.sand_mid)
	show_standing(_standing)


func show_standing(standing: RankStanding) -> void:
	_standing = standing
	_medal.repaint()
	_words.repaint()


## 日が下から砂で満ちる。
func fill(tween: Tween, at: float, seconds: float) -> void:
	_pour(0.0)
	tween.tween_callback(_sand.show).set_delay(at)
	(
		tween
		. tween_method(_pour, 0.0, 1.0, seconds)
		. set_delay(at)
		. set_ease(Tween.EASE_IN_OUT)
		. set_trans(Tween.TRANS_SINE)
	)


## 満ちきったところで新しい段位に替わり、砂が引く。
func swap(to: RankStanding, tween: Tween, at: float) -> void:
	tween.tween_callback(show_standing.bind(to)).set_delay(at)
	(
		tween
		. tween_property(_medal, "scale", Vector2.ONE, SWAP_SECONDS)
		. from(Vector2.ONE * POP)
		. set_delay(at)
		. set_ease(Tween.EASE_OUT)
		. set_trans(Tween.TRANS_BACK)
	)
	tween.tween_property(_words, "modulate:a", 1.0, SWAP_SECONDS).from(0.0).set_delay(at)
	tween.tween_property(_sand, "modulate:a", 0.0, DRAIN_SECONDS).set_delay(at)


## 動きを終えた形。
func settle(standing: RankStanding) -> void:
	_sand.hide()
	_medal.scale = Vector2.ONE
	_words.modulate.a = 1.0
	show_standing(standing)


func _pour(level: float) -> void:
	_paint.set_shader_parameter("level", level)


func _paint_medal(shape: PaintedShape) -> void:
	var font := UiFonts.display_font(TextGlyphs.ui_font())
	RankMedal.draw_medal(shape, Vector2.ZERO, _plan.medal, _standing.tier, font)


func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var align := HORIZONTAL_ALIGNMENT_CENTER if _plan.centered else left
	var at := _plan.name_at
	var name_wide := SandText.title(
		shape, _standing.label(), at, _plan.name_px, palette.text, 1.0, align
	)
	var stars := at + _plan.stars_gap
	if not _plan.stars_below:
		stars.x += name_wide
	if _plan.centered:
		stars.x -= _standing.stars_width(_plan.star) * 0.5
	_standing.draw_stars(shape, stars, _plan.star, palette)
	var next_at := Vector2(at.x, _plan.next_y)
	SandText.line(shape, _standing.next_line(), next_at, _plan.next_px, palette.accent, align)
	if _plan.centered:
		return
	at.y = _plan.note_y
	for note: Array in _notes(palette):
		at.x += SandText.line(shape, note[0], at, _plan.note_px, note[1]) + _plan.note_gap
	var season := Vector2(_plan.name_at.x, at.y + _plan.note_pitch)
	if _plan.note_pitch == 0.0 or at.x == _plan.name_at.x:
		season = at
	SandText.line(shape, _standing.season_line(), season, _plan.note_px, palette.soft)


## 連勝。ボーナスの乗る次の1勝だけを明るく出す。
func _notes(palette: SandPalette) -> Array[Array]:
	var notes: Array[Array] = []
	if _standing.tier != RankRules.PLATINUM_KEY and _standing.streak >= STREAK_FROM:
		notes.append([STREAK % _standing.streak, palette.soft])
		var gain := RankRules.star_gain(_standing.streak + 1)
		if gain > 1:
			notes.append([BONUS % gain, palette.accent])
	return notes
