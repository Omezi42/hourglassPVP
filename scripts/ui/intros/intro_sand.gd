class_name IntroSand
extends Control
## みんなのデッキの尾根の砂の絵(Architecture.md 10.14節)。形の違う数種を1度だけ描き、どの尾根もそれを貼る。
## 最後の尾根には、画面の下まで続く背の高い1枚を使う。

const KINDS := 3
const LAST := KINDS
## 尾根の線。x=幅に対する位置 / y=左の盛り上がり(0)から右の低い所(1)まで / z=種類ごとの上下の揺れ。
const CREST: Array[Vector3] = [
	Vector3(-0.016, 0.08, 5.0),
	Vector3(0.13, 0.01, 0.0),
	Vector3(0.30, 0.0, 4.0),
	Vector3(0.52, 0.90, 0.0),
	Vector3(0.66, 1.0, 0.0),
	Vector3(0.84, 1.0, -4.0),
	Vector3(1.016, 1.0, 6.0),
]
const SWAYS: Array[float] = [1.0, -1.0, 0.35, -0.45]
## 絵を描き始める高さ。盛り上がりの頂から下がった所。
const TOP_DROP := 20.0
## 次の尾根のくぼみの下まで続けておく長さ。
const BELOW := 44.0
## 裾の色が深くなりきる所(次の尾根までの長さに対する比)。
const DEEP := 0.8
const DEEP_LAST := 2.0

var _look: IntroRidge.Look
var _palette: SandPalette
var _sharpness := 0.0
var _layers: Array[SandScene.Layer] = []
var _waiting: Array[SandScene.Layer] = []


func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for kind in KINDS + 1:
		var layer := SandScene.Layer.new(SandScene.FRONT_SHADER)
		_layers.append(layer)
		add_child(layer)
	set_process(false)


func _ready() -> void:
	get_tree().root.size_changed.connect(
		func() -> void:
			if _look != null:
				prepare(_look)
	)


## 絵を描く。向き・色・細かさが前と同じなら描き直さない。
func prepare(look: IntroRidge.Look) -> void:
	var sharpness := clampf(ScreenOrientation.pixel_scale(), 1.0, SandScene.MAX_SHARPNESS)
	var palette := SandPalette.today()
	if _look == look and _palette == palette and _sharpness == sharpness:
		return
	_look = look
	_palette = palette
	_sharpness = sharpness
	for kind in KINDS + 1:
		_assign(kind)
	# 1コマに1枚ずつ描く。
	_waiting = _layers.duplicate()
	set_process(true)


func texture_of(kind: int) -> Texture2D:
	return _layers[kind].texture


## 絵の大きさ。尾根(`IntroRidge`)の左上から描く。
func size_of(kind: int) -> Vector2:
	var tall := _look.head + _look.pitch + BELOW
	return Vector2(_look.wide, ScreenOrientation.base_size().y if kind == LAST else tall)


## 尾根の線の高さ。`x` も戻り値も、尾根の左上から。
static func crest_at(look: IntroRidge.Look, kind: int, x: float) -> float:
	return _front(look, kind, Vector2.ZERO).crest_at(x)


static func _front(look: IntroRidge.Look, kind: int, shift: Vector2) -> SandFront:
	var front := SandFront.new()
	front.tone = SandFront.Tone.COLD
	front.top = look.head - look.rise + TOP_DROP + shift.y
	for point in CREST:
		var y := look.head - look.rise * (1.0 - point.y) + point.z * SWAYS[kind]
		front.crest.append(Vector2(point.x * look.wide, y) + shift)
	return front


func _assign(kind: int) -> void:
	var layer := _layers[kind]
	# 種類ごとに、並んだときの高さの模様で描く(同じ砂の濃淡が続けて並ばないように)。
	var shift := Vector2(0.0, _look.first - _look.head + _look.pitch * kind)
	layer.cover(Rect2(shift, size_of(kind)), _sharpness)
	var front := _front(_look, kind, shift)
	var deep := _look.pitch * (DEEP_LAST if kind == LAST else DEEP)
	var values := SandScene.front_values(
		front, _palette, _look.head + deep + shift.y, _look.pattern_scale
	)
	var crest := PackedVector2Array(front.crest)
	crest.resize(SandScene.CRESTS)
	values["crest"] = crest
	values["crest_n"] = CREST.size()
	layer.assign(values)


func _process(_delta: float) -> void:
	_waiting.pop_front().render()
	set_process(not _waiting.is_empty())
