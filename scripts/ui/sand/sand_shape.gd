class_name SandShape
extends RefCounted
## 砂粒の像の、粒の並び(Architecture.md 10.10.4節)。カードのモチーフの絵を細かい升目で拾い、縁・日の当たる所・
## 陰・囲まれた内側に分ける。1度作ったら控える。

enum Tone { RIM, LIT, BODY, SHADE, HOLLOW }

## カードごとのモチーフ(鐘・槌・蜂)の白い絵。紋章(器の影)とは別に持つ。
const MOTIF := "res://assets/hourglasses/emblems/%s.png"
## 縦の升目の数。小さく出す像(群れの1匹)は粗いほうを使う。
const FINE := 46
const COARSE := 24
const OPAQUE := 0.5
const JITTER := 0.32
## 光は左上から差す。
const LIGHT := Vector2i(-2, -2)

static var _made := {}

## 像の高さを1とした位置。
var points := PackedVector2Array()
var tones := PackedByteArray()
var cells := FINE


static func of(card: CardData, fineness := FINE) -> SandShape:
	var key := "%s|%d" % [card.id, fineness]
	if not _made.has(key):
		_made[key] = SandShape.new(_motif(card), fineness)
	return _made[key]


static func _motif(card: CardData) -> Texture2D:
	var path := MOTIF % card.id
	return load(path) if ResourceLoader.exists(path) else card.emblem


func _init(texture: Texture2D, fineness: int) -> void:
	cells = fineness
	var image := texture.get_image()
	if image == null:
		return
	if image.is_compressed():
		image.decompress()
	image.resize(cells, cells, Image.INTERPOLATE_BILINEAR)
	var solid := PackedByteArray()
	solid.resize(cells * cells)
	for y in cells:
		for x in cells:
			solid[y * cells + x] = 1 if image.get_pixel(x, y).a > OPAQUE else 0
	var outside := _flood(solid)
	var random := RandomNumberGenerator.new()
	random.seed = cells
	for y in cells:
		for x in cells:
			if outside[y * cells + x] == 1:
				continue
			var shake := Vector2(random.randf_range(-1, 1), random.randf_range(-1, 1)) * JITTER
			points.append((Vector2(x + 0.5, y + 0.5) + shake) / cells - Vector2(0.5, 0.5))
			tones.append(_tone(solid, outside, Vector2i(x, y)))


func _tone(solid: PackedByteArray, outside: PackedByteArray, at: Vector2i) -> Tone:
	for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if _open_at(outside, at + side):
			return Tone.RIM
	if solid[at.y * cells + at.x] == 0:
		return Tone.HOLLOW
	if _open_at(outside, at + LIGHT) or not _filled(solid, at + LIGHT):
		return Tone.LIT
	if _open_at(outside, at - LIGHT) or not _filled(solid, at - LIGHT):
		return Tone.SHADE
	return Tone.BODY


## 外から続いている空きの升。囲まれた空き(鐘の胴の中など)は像の内側として扱う。
func _flood(solid: PackedByteArray) -> PackedByteArray:
	var outside := PackedByteArray()
	outside.resize(cells * cells)
	var open: Array[Vector2i] = []
	for i in cells:
		open.append_array(
			[Vector2i(i, 0), Vector2i(i, cells - 1), Vector2i(0, i), Vector2i(cells - 1, i)]
		)
	while not open.is_empty():
		var at: Vector2i = open.pop_back()
		if at.x < 0 or at.y < 0 or at.x >= cells or at.y >= cells:
			continue
		var index := at.y * cells + at.x
		if outside[index] == 1 or solid[index] == 1:
			continue
		outside[index] = 1
		for side: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			open.append(at + side)
	return outside


func _open_at(outside: PackedByteArray, at: Vector2i) -> bool:
	if at.x < 0 or at.y < 0 or at.x >= cells or at.y >= cells:
		return true
	return outside[at.y * cells + at.x] == 1


func _filled(solid: PackedByteArray, at: Vector2i) -> bool:
	return solid[at.y * cells + at.x] == 1
