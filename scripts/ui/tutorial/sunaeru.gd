class_name Sunaeru
extends Node2D
## 案内役のすなえる(GameDesign.md 18章)。盤面に立つ「サンド」の器そのものへ、天使の輪・羽・目を足して描く。
## 口は描かない。話しているあいだは首を砂が落ち、目は押してほしい場所を追う。
##
## **原点は足元の中央。**形は1度だけ描き、動かすのは位置・傾き・拡大だけ。寸法は器の設計図の単位。

const ART_KEY := "sand"
## 器の高さに対する、輪の上端までの高さ。
const FULL_HEIGHT := 1.16
## 下の部屋を顔にするため、砂は上の部屋にだけ入れる。話すあいだだけ、少し落ちる。
const SAND := Vector2(0.72, 0.0)
## 目が見えるように、ガラスの中を明るい灰色にする。
const AIR := Vector3(0.80, 0.018, 265.0)

const EYE_AT := Vector2(35.0, -158.0)
const EYE := Vector2(15.0, 21.0)
const EYE_TONE := Vector3(0.20, 0.03, 40.0)
const GLINT_AT := Vector2(-4.0, -8.0)
const GLINT := 6.0
const CHEEK_AT := Vector2(56.0, -132.0)
const CHEEK := Vector2(17.0, 9.0)
const CHEEK_TONE := Vector3(0.72, 0.13, 20.0)
const CHEEK_ALPHA := 0.75
## 目が動く幅と、追いつく速さ。
const LOOK_REACH := Vector2(9.0, 7.0)
const LOOK_SPEED := 9.0
const BLINK_EVERY := 3.4
const BLINK_SECONDS := 0.16

const HALO_AT := Vector2(0.0, -578.0)
const HALO := Vector2(82.0, 17.0)
const HALO_WIDTH := 13.0
const HALO_SWAY := 6.0

const WING_AT := Vector2(96.0, -300.0)
## 羽の1枚ずつの、向き(度)・長さ・幅。後ろから描く。
const FEATHERS: Array[Vector3] = [
	Vector3(-50.0, 286.0, 37.0), Vector3(-24.0, 250.0, 36.0), Vector3(3.0, 196.0, 32.0)
]
const FEATHER_POINTS := 26
## 先へ行くほど上へ反る角度(度)と、影が始まる所(幅の中の、上の縁を-1・下の縁を1とした高さ)。
const FEATHER_BEND := -34.0
const FEATHER_SHADE := 0.25
const FLAP := 0.10
const FLAP_SECONDS := 1.9
const CHEER_FLAP := 0.34
const CHEER_FLAP_SECONDS := 0.16

## ふわふわと上下する幅(器の高さに対する比)と、1往復の秒数。
const BOB := 0.028
const BOB_SECONDS := 2.6
const HOP := 0.16
const HOP_SECONDS := 0.5

var _body := Node2D.new()
var _vessel := HourglassVessel.new()
var _wings: Array[PaintedShape] = []
var _eyes: Array[PaintedShape] = []
var _halo := PaintedShape.new(_paint_halo)
var _tall := 100.0
var _time := 0.0
var _cheer := 0.0
var _talk := 0.0
## 見ている向き(長さ1まで)と、いまの目の位置。
var _look := Vector2.ZERO
var _gaze := Vector2.ZERO


func _init() -> void:
	for side: float in [-1.0, 1.0]:
		var wing := PaintedShape.new(_paint_wing)
		wing.position = Vector2(WING_AT.x * side, WING_AT.y)
		wing.scale.x = side
		_wings.append(wing)
		_body.add_child(wing)
	_body.add_child(_vessel)
	for side: float in [-1.0, 1.0]:
		var eye := PaintedShape.new(_paint_eye)
		_eyes.append(eye)
		_body.add_child(eye)
		var cheek := PaintedShape.new(_paint_cheek)
		cheek.position = Vector2(CHEEK_AT.x * side, CHEEK_AT.y)
		_body.add_child(cheek)
	_halo.position = HALO_AT
	_body.add_child(_halo)
	add_child(_body)
	visibility_changed.connect(func() -> void: set_process(is_visible_in_tree()))


## 器の高さ。輪はこの上へ出る。
func stand(tall: float) -> void:
	_tall = tall
	var unit := tall / HourglassForms.BOX.y
	_vessel.show_form(ART_KEY, HourglassForms.BOX.y, tall * ScreenOrientation.pixel_scale())
	_vessel.tint_air(SandPalette.lch(AIR.x, AIR.y, AIR.z))
	_vessel.pour(SAND.x, SAND.y)
	_body.scale = Vector2.ONE * unit
	_pose()


## 目を向ける先(親の座標)。`Vector2.INF` なら正面。
func look_at_spot(spot: Vector2) -> void:
	if spot == Vector2.INF:
		_look = Vector2.ZERO
		return
	var way := spot - (position + EYE_AT * Vector2(0.0, _body.scale.y))
	_look = (way / (_tall * 2.0)).limit_length(1.0)


## 1度だけ跳ねて、羽ばたく。
func cheer() -> void:
	_cheer = HOP_SECONDS


## この秒数のあいだ話す(首を砂が落ちる)。
func talk(seconds: float) -> void:
	_talk = seconds
	_vessel.pour(SAND.x, SAND.y, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_cheer = maxf(_cheer - delta, 0.0)
	if _talk > 0.0:
		_talk -= delta
		if _talk <= 0.0:
			_vessel.pour(SAND.x, SAND.y)
	_gaze = _gaze.lerp(_look, minf(delta * LOOK_SPEED, 1.0))
	_pose()


func _pose() -> void:
	var hop := sin((1.0 - _cheer / HOP_SECONDS) * PI) * HOP if _cheer > 0.0 else 0.0
	var bob := (sin(_time * TAU / BOB_SECONDS) + 1.0) * 0.5 * BOB
	_body.position.y = -(hop + bob) * _tall
	var flap := sin(_time * TAU / FLAP_SECONDS) * FLAP
	if _cheer > 0.0:
		flap = sin(_time * TAU / CHEER_FLAP_SECONDS) * CHEER_FLAP
	var shut := fposmod(_time, BLINK_EVERY) < BLINK_SECONDS
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		_wings[i].rotation = flap * side
		_eyes[i].position = Vector2(EYE_AT.x * side, EYE_AT.y) + _gaze * LOOK_REACH
		_eyes[i].scale.y = 0.12 if shut else 1.0
	_halo.position.y = HALO_AT.y - sin(_time * TAU / BOB_SECONDS + 1.0) * HALO_SWAY


func _paint_wing(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	var palette := SandPalette.today()
	var shade := palette.text.lerp(palette.mid_lit, 0.35)
	for feather in FEATHERS:
		var way := Vector2.from_angle(deg_to_rad(feather.x))
		var whole := _feather(way, feather.y, feather.z, -1.0)
		ShapePaint.colored_polygon(ci, whole, palette.text)
		var under := _feather(way, feather.y, feather.z, FEATHER_SHADE)
		ShapePaint.colored_polygon(ci, under, shade)
		ShapePaint.polyline(ci, whole + PackedVector2Array([whole[0]]), shade, 4.0, true)


## 付け根が細く、先が丸い、上へ反った羽。`from` は幅の中で描き始める高さ(-1 なら上の縁から)。
static func _feather(way: Vector2, length: float, half: float, from: float) -> PackedVector2Array:
	var low := PackedVector2Array()
	var high := PackedVector2Array()
	for i in FEATHER_POINTS + 1:
		# 丸い先に点を多く割り当てる。
		var t := 1.0 - pow(1.0 - float(i) / FEATHER_POINTS, 2.2)
		var here := way.rotated(deg_to_rad(FEATHER_BEND) * t * t)
		var side := here.orthogonal() * -1.0
		var wide := half * sqrt(maxf(1.0 - t * t * t * t, 0.0)) * smoothstep(-0.25, 0.75, t)
		low.append(here * length * t + side * wide)
		high.append(here * length * t + side * wide * from)
	high.reverse()
	low.append_array(high.slice(1, FEATHER_POINTS + 1))
	return low


func _paint_eye(shape: PaintedShape) -> void:
	var ci := shape.get_canvas_item()
	UiKit.fill(
		ci, UiKit.ellipse(Vector2.ZERO, EYE), SandPalette.lch(EYE_TONE.x, EYE_TONE.y, EYE_TONE.z)
	)
	ShapePaint.circle(ci, GLINT_AT, GLINT, SandPalette.today().text)


func _paint_cheek(shape: PaintedShape) -> void:
	var tone := SandPalette.lch(CHEEK_TONE.x, CHEEK_TONE.y, CHEEK_TONE.z)
	UiKit.fill(
		shape.get_canvas_item(), UiKit.ellipse(Vector2.ZERO, CHEEK), Color(tone, CHEEK_ALPHA)
	)


func _paint_halo(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var ci := shape.get_canvas_item()
	UiPaint.draw_ellipse_ring(ci, Vector2.ZERO, HALO, palette.accent, HALO_WIDTH, 48)
	var lit := Color(palette.text, 0.8)
	UiPaint.draw_ellipse_ring(ci, Vector2(0.0, -2.0), HALO, lit, HALO_WIDTH * 0.3, 48)
