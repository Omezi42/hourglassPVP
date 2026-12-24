class_name CardArtLayer
extends Control
## 場の駒の「砂に残る印(くぼみ・輪)」と「器」を、`CardView` の背面へ敷く子ノード(Architecture.md 4.0節)。
##
## **演出で動くのは器だけ。**器を別ノードにして `position` / `rotation` で動かせば、名前や輪を
## 毎コマ描き直さずに済む。親の描画の順(くぼみ → 器 → 吹き寄せ砂 → 名前と数字)は、
## 層を `show_behind_parent` で親の背面へ並べて保つ。

enum Part { GROUND, ART }

## 砂から立つあいだ、足元より下を切り抜くための余白(器は枠より横へ張り出す)。
const PAD := 24.0
const CLIP_BELOW := 3.0
## 出したターンの駒は、砂へ少し沈んで見せる(GameDesign.md 9章)。
const FRESH_SINK := 5.0
## 動き終えた駒の器の陰りと、陰るまでの秒数。
const REST_SHADE := Color(0.80, 0.77, 0.84)
const REST_SECONDS := 0.25
## 硝子の膜。器を包む薄い楕円と、左上の照り。
const FILM_CENTER := 0.53
const FILM_RADII := Vector2(0.34, 0.47)
const FILM_ALPHA := 0.13
const FILM_RIM_ALPHA := 0.55
const FILM_RIM := 1.6

## 砂から立っている割合。1で立ちきる。
var rise := 1.0:
	set(value):
		rise = value
		clip_contents = value < 1.0
		_place_vessel()
## 反転の途中のガラスの傾き。
var turn := 0.0:
	set(value):
		turn = value
		pour()
## 反転で持ち上がる高さ。
var lift := 0.0:
	set(value):
		lift = value
		_place_vessel()
## 器の伸び縮み(効果の溜め)。足元を軸に掛ける。
var stretch := Vector2.ONE:
	set(value):
		stretch = value
		if _vessel != null:
			_vessel.scale = value * CardView.BOARD_ART_SIDE / HourglassForms.BOX.y
var flash := 0.0:
	set(value):
		flash = value
		if _vessel != null:
			_vessel.flash = value

var _view: CardView
var _part: Part
var _vessel: HourglassVessel
## 器の手前に重ねる硝子の膜。
var _film: PaintedShape
var _resting := false
var _shade: Tween


func _init(view: CardView, part: Part) -> void:
	_view = view
	_part = part
	show_behind_parent = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## 駒の枠に合わせる。器の層は、立ち上がりの切り抜きが足元に来る大きさにする。
func fit() -> void:
	if _part == Part.GROUND:
		size = _view.size
		return
	size = Vector2(_view.size.x + PAD * 2.0, PAD + CardView.FOOT_Y + CLIP_BELOW)
	pivot_offset = foot()
	pose(Vector2.ZERO, 0.0)


## 器をずらし、足元を軸に傾ける(攻撃・被弾)。
func pose(offset: Vector2, angle: float) -> void:
	position = offset - Vector2(PAD, PAD)
	rotation = angle


## 動き終えた駒は、器だけが少し陰る。`lively` でなければ動かさずに変える(駒が入れ替わったとき)。
func rest(on: bool, lively: bool) -> void:
	if on == _resting:
		return
	_resting = on
	if _shade != null and _shade.is_valid():
		_shade.kill()
	var goal := REST_SHADE if on else Color.WHITE
	if not lively or not is_inside_tree():
		modulate = goal
		return
	_shade = create_tween()
	_shade.tween_property(self, "modulate", goal, REST_SECONDS)


## 足元(この層の中の位置)。
func foot() -> Vector2:
	return Vector2(PAD + _view.size.x * 0.5, PAD + CardView.FOOT_Y)


## 器を手放して渡す(砕ける・沈む・手札へ戻る演出が引き取る)。
func release() -> HourglassVessel:
	var freed := _vessel if _vessel != null and _vessel.visible else null
	if freed == null:
		return null
	_vessel = null
	remove_child(freed)
	freed.position -= Vector2(PAD, PAD)
	return freed


## いま見せている量の砂を注ぐ。
func pour() -> void:
	if _vessel == null or _view.card == null:
		return
	var levels: Vector2 = _view.motion.levels
	_vessel.pour_stats(levels.x, levels.y, _view.card.total_sand, turn, _view.motion.flow)


func _draw() -> void:
	var stands := _view.mode == CardView.Mode.BOARD and _view.stands()
	if _part == Part.GROUND:
		if _view.mode == CardView.Mode.BOARD:
			CardViewPaint.ground(_view, self)
		return
	if not stands:
		_hide_vessel()
		return
	if not HourglassForms.has_vessel(_view.card.art_key()):
		_hide_vessel()
		var middle := foot() - Vector2(0.0, CardView.BOARD_ART_SIDE * 0.5)
		var radius := CardView.BOARD_ART_SIDE * HourglassArt.STAND_IN_RATIO * 0.75
		SandMarks.seal(self, middle, radius, _view.card, _view.tint())
		return
	_show_vessel()


func _show_vessel() -> void:
	if _vessel == null:
		_vessel = HourglassVessel.new()
		add_child(_vessel)
	var key := _view.card.art_key()
	if _vessel.art_key != key:
		_vessel.show_form(key, CardView.BOARD_ART_SIDE, _pixels())
	_vessel.visible = true
	_vessel.modulate = _view.tint()
	_place_vessel()
	pour()
	var glassy: bool = _view.unit != null and _view.unit.glass_intact
	if _film == null and glassy:
		_film = PaintedShape.new(_paint_film)
		add_child(_film)
	if _film != null:
		_film.visible = glassy
		move_child(_film, -1)


## 器の高さの画素。拡大して立てるときは、そのぶん細かく焼く。
func _pixels() -> float:
	return CardView.board_art_pixels() * maxf(_view.base_scale, 1.0)


func _hide_vessel() -> void:
	if _vessel != null:
		_vessel.visible = false
	if _film != null:
		_film.visible = false


func _place_vessel() -> void:
	if _vessel == null:
		return
	var sink := FRESH_SINK if _view.unit != null and _view.unit.is_fresh() else 0.0
	sink += CardView.BOARD_ART_SIDE * (1.0 - rise)
	_vessel.position = foot() + Vector2(0.0, sink - lift)
	if _film != null:
		_film.position = _vessel.position


func _paint_film(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	var side := CardView.BOARD_ART_SIDE
	var center := Vector2(0.0, -side * FILM_CENTER * 0.96)
	var shell := UiKit.ellipse(center, FILM_RADII * side)
	var tone := SandPalette.select.lightened(0.35)
	UiKit.vgrad(ci, shell, [[0.0, Color(tone, FILM_ALPHA * 1.7)], [1.0, Color(tone, 0.02)]], true)
	UiKit.stroke(ci, shell, Color(tone, FILM_RIM_ALPHA), FILM_RIM)
	var shine := PackedVector2Array()
	for i in 9:
		var angle := lerpf(PI * 1.08, PI * 1.38, i / 8.0)
		shine.append(center + Vector2(cos(angle), sin(angle)) * FILM_RADII * side * 0.88)
	ShapePaint.polyline(ci, shine, Color(1.0, 1.0, 1.0, FILM_RIM_ALPHA), 3.0, true)
