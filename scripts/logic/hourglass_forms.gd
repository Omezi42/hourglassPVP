class_name HourglassForms
extends RefCounted
## 器の形と、使う大きさに描いた部品の控え(Architecture.md 10.19節)。
##
## 形は SVG で持ち、使う大きさに合わせて画素へ描く。1種に約2msかかるため、対局の前などに
## `request()` で頼んでおき、`StillBaker` の順番で少しずつ済ませる。`SoundBank` と同じ static だけの流儀。

const FORM_DIR := "res://data/hourglass_forms"
const TABLE_PATH := "res://data/hourglass_sands.tres"
## 設計図の大きさと、床に触れる高さ(下端から少し上。足元は砂に埋まる)。
const BOX := Vector2(440, 560)
const FOOT_Y := 540.0
const BACK := "back"
const FRONT := "front"
const MARK := "mark"
## 砂の質感。並びは `glass.gdshader` の KIND_* と同じ。
const KINDS: Array[String] = ["sand", "grain", "liquid", "crystal", "glow", "stardust"]
const LIQUID := 2
## 部品を描く倍率の段。端数の大きさで控えを増やさない。**いちばん下の段は、場の駒・札の面・一覧が
## 同じ1枚を共用する大きさ**(縮めて出すところは縮小版(mipmap)が受け持つ)。
const SCALES: Array[float] = [0.5, 1.0, 2.0]
## 表示より少しだけ粗くてよい割合(縁のぼけが見えない範囲)。
const SCALE_SLACK := 0.9
## 表に無いカードの砂の色。
const DEFAULT_SAND := Color(0.93, 0.66, 0.24)
## 紋章は小さくしか出さないので、大きさは1つだけ持つ。
const MARK_SIDE := 560.0
const MARK_SCALE := 0.25
const MARK_KEY := "mark|%s"

static var _table: HourglassSandTable
static var _forms: Dictionary = {}
static var _layers: Dictionary = {}


## 形がまだ描かれていないカードは null。
static func form(art_key: String) -> HourglassFormData:
	if not _forms.has(art_key):
		var path := "%s/%s.tres" % [FORM_DIR, art_key]
		_forms[art_key] = load(path) if ResourceLoader.exists(path) else null
	return _forms[art_key]


## 器として描けるか(砂術と、形の無いカードは false)。
static func has_vessel(art_key: String) -> bool:
	var found := form(art_key)
	return found != null and found.is_vessel()


static func sand_color(art_key: String) -> Color:
	var table := _sands()
	return table.sand_of(art_key) if table.has(art_key) else DEFAULT_SAND


static func sand_kind(art_key: String) -> int:
	return maxi(KINDS.find(_sands().texture_of(art_key)), 0)


## カード固有の紋章(白い影)。形の無いカードは null。
static func mark(art_key: String) -> Texture2D:
	var found := form(art_key)
	if found == null:
		return null
	var side := int(MARK_SIDE * MARK_SCALE)
	return StillBaker.raster(
		MARK_KEY % art_key,
		Vector2i(side, side),
		func() -> Image:
			var image := _paint(found, MARK, MARK_SCALE)
			image.fix_alpha_edges()
			return image
	)


## 画面で高さ `pixels` の器に使う段。
static func scale_for(pixels: float) -> float:
	for step in SCALES:
		if step >= pixels / BOX.y * SCALE_SLACK:
			return step
	return SCALES.back()


## 部品の絵(**乗算済みアルファ**。`skin.gdshader` が割り戻す)。まだ無ければその場で描く。
## 縁の色を埋める `fix_alpha_edges()` はラスタ化そのものの4倍かかるため、この形で縁の黒ずみを避ける。
static func layer(art_key: String, part: String, step: float) -> Texture2D:
	var key := _layer_key(art_key, part, step)
	if not _layers.has(key):
		var image := _paint(form(art_key), part, step)
		image.premultiply_alpha()
		image.generate_mipmaps()
		_layers[key] = ImageTexture.create_from_image(image)
	return _layers[key]


## 使う前に部品を描いておくよう頼む。先に渡したものから済ませる。
static func request(art_keys: Array, step: float) -> void:
	for art_key: String in art_keys:
		if not has_vessel(art_key):
			continue
		for part: String in [BACK, FRONT]:
			if not _layers.has(_layer_key(art_key, part, step)):
				StillBaker.later(layer.bind(art_key, part, step))


static func _layer_key(art_key: String, part: String, step: float) -> String:
	return "%s|%s|%.2f" % [art_key, part, step]


static func _paint(of: HourglassFormData, part: String, step: float) -> Image:
	var image := Image.new()
	image.load_svg_from_string(of.svg(part), step)
	return image


static func _sands() -> HourglassSandTable:
	if _table == null:
		_table = load(TABLE_PATH)
	return _table
