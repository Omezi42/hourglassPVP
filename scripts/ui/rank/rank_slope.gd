class_name RankSlope
extends Control
## 砂丘の坂に並ぶ段位の徽章(GameDesign.md 28章「ランク画面」)。左がブロンズ1、右の頂がプラチナ。
## いまの段位の場所には徽章の代わりに自分の器(`figure`)が立つ。器は砂の後ろに立つので、置く層は使う側が決める。

const POSE := "rank"
## 昇格の場面の姿。坂を下げて、上を大きな段位に空ける。
const RISE_POSE := "rank_rise"
const REWARD := "%d砂金"
## 器の足元が砂に埋まる深さ。
const BURY := 14.0
## 徽章の中心を、坂の線からどれだけ下げるか(半径に対する比)。
const SINK := 0.72
const HOPS := 2
const HOP := 11.0
const LEAN := 0.09
const POUR := Vector3(0.58, 0.42, 1.0)
const LIGHT_SECONDS := 0.24

var figure := HourglassVessel.new()
var _plan := Plan.new()
var _pose := POSE
var _here := 0
## ここまでの徽章が明るい。
var _lit := 0
var _peak := 0
var _tiers := RankRules.ladder()
var _medals: Array[PaintedShape] = []
var _words := PaintedShape.new(_paint_words)


## 横と縦の座標の組。
class Plan:
	extends RefCounted
	## 両端の徽章の x。
	var span := Vector2(84.0, 1196.0)
	var radius := 25.0
	var tall := 104.0
	## 帯の名前と報酬の、坂の線からの下がり。
	var name_drop := 80.0
	var prize_drop := 103.0
	var name_px := 17
	var prize_px := 16
	## 右端の帯の字を右揃えにする位置。負なら中央揃えのまま。
	var last_x := -1.0
	## 帯の字を右へ、右端の帯の字を下へずらす(縦は坂が急で、隣の徽章に触れるため)。
	var shift := Vector2.ZERO


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.span = Vector2(42.0, 678.0)
	plan.radius = 19.0
	plan.tall = 96.0
	plan.name_drop = 68.0
	plan.prize_drop = 94.0
	plan.name_px = 21
	plan.prize_px = 20
	plan.last_x = 706.0
	plan.shift = Vector2(16.0, 20.0)
	return plan


func _init(pose := POSE) -> void:
	_pose = pose
	_words.visible = pose == POSE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_words)
	for i in _tiers.size():
		var medal := PaintedShape.new(_paint_medal.bind(i))
		_medals.append(medal)
		add_child(medal)


func compose(portrait: bool) -> void:
	_plan = _portrait_plan() if portrait else Plan.new()
	for i in _medals.size():
		_medals[i].position = _foot(i) + Vector2(0.0, _plan.radius * SINK)
	figure.show_form(_own_form(), _plan.tall, _plan.tall * ScreenOrientation.pixel_scale())
	figure.pour(POUR.x, POUR.y, 0.0, 0.0)
	_refresh()


func show_standing(standing: RankStanding) -> void:
	_here = _tiers.find(standing.tier)
	_lit = _here
	_peak = maxi(_tiers.find(standing.peak), _here)
	_refresh()


func _refresh() -> void:
	for i in _medals.size():
		_medals[i].visible = i != _here
		_medals[i].modulate.a = 1.0
		_medals[i].repaint()
	_words.repaint()
	_place_figure(float(_here), 0.0)


## 次の段位の場所まで歩いて登る。着いた足元の徽章が明るくなり、器の下へ隠れる。
func climb(to: RankStanding, tween: Tween, at: float, seconds: float) -> void:
	var from := _here
	_here = _tiers.find(to.tier)
	var left := _medals[from]
	left.modulate.a = 0.0
	left.show()
	left.repaint()
	tween.tween_callback(_light_up).set_delay(at + seconds * 0.5)
	tween.tween_method(_walk.bind(from), 0.0, 1.0, seconds).set_delay(at)
	tween.tween_property(left, "modulate:a", 1.0, LIGHT_SECONDS).set_delay(at + seconds * 0.4)
	var leave := at + seconds
	tween.tween_property(_medals[_here], "modulate:a", 0.0, LIGHT_SECONDS).set_delay(leave)


func _light_up() -> void:
	_lit = _here
	_medals[_here].repaint()


func _walk(gone: float, from: int) -> void:
	_place_figure(lerpf(from, _here, gone), gone)


func _place_figure(step: float, gone: float) -> void:
	figure.position = _foot(step) + Vector2(0.0, BURY - absf(sin(gone * PI * HOPS)) * HOP)
	figure.rotation = sin(gone * TAU * HOPS * 0.5) * LEAN


func _foot(step: float) -> Vector2:
	var x := lerpf(_plan.span.x, _plan.span.y, step / (_tiers.size() - 1))
	return Vector2(x, SandLand.front_of(_pose, 0).crest_at(x))


## 選んでいるデッキの先頭の器。形のまだ無い札は飛ばす。
static func _own_form() -> String:
	for card in DeckDune.kinds_of(CardDeckSave.selected_deck()):
		if HourglassForms.has_vessel(card.art_key()):
			return card.art_key()
	return MeetingSpot.VESSEL


func _paint_medal(shape: PaintedShape, index: int) -> void:
	var font := UiFonts.display_font(TextGlyphs.ui_font())
	var ahead := index > _lit
	RankMedal.draw_medal(shape, Vector2.ZERO, _plan.radius, _tiers[index], font, ahead)


func _paint_words(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var peak := RankRules.bracket_of(_tiers[_peak])
	var first := 0
	for bracket: String in RankProgress.SEASON_REWARDS:
		var steps: int = RankRules.BRACKET_STEPS.get(bracket, 1)
		var at := _foot(first + (steps - 1) * 0.5)
		first += steps
		var align := HORIZONTAL_ALIGNMENT_CENTER
		if first < _tiers.size():
			at.x += _plan.shift.x
		elif _plan.last_x > 0.0:
			at = Vector2(_plan.last_x, at.y + _plan.shift.y)
			align = HORIZONTAL_ALIGNMENT_RIGHT
		var name: String = RankRules.BRACKET_NAMES.get(bracket, RankRules.PLATINUM_NAME)
		var prize := REWARD % RankProgress.SEASON_REWARDS[bracket]
		var color := palette.ink if bracket == peak else palette.ink_soft
		var name_at := at + Vector2(0.0, _plan.name_drop)
		SandText.line(shape, name, name_at, _plan.name_px, palette.ink, align)
		var prize_at := at + Vector2(0.0, _plan.prize_drop)
		SandText.line(shape, prize, prize_at, _plan.prize_px, color, align)
