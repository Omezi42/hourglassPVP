class_name SandForms
## カードの演出が使う像のうち、モチーフの絵そのままではない形(Architecture.md 10.10.4節)。1度作ったら控える。
## 控えは `SandMove` や各カードの演出へ置かない(対局画面のスクリプトごと終了まで残り、終了時に落ちる。Pitfalls.md)。

## 札の形の、升目に対する枠の内側と、中の線までの幅。
const SLIP_HALF := Vector2(0.36, 0.48)
const SLIP_LINE := 0.075

static var _made := {}


## カードのモチーフのうち、`keeps`(高さを1とした位置を受ける)が真を返す所だけの像。飾りの星や線を外し、
## 囲まれた内側も面の色で埋める。
static func trimmed(card: CardData, keeps: Callable) -> SandShape:
	var key := "trimmed|" + card.id
	if _made.has(key):
		return _made[key]
	var whole := SandShape.of(card)
	var made := SandShape.new(load(SandShape.MOTIF % card.id), whole.cells)
	made.points.clear()
	made.tones.clear()
	for i in whole.points.size():
		if keeps.call(whole.points[i]):
			made.points.append(whole.points[i])
			var hollow := whole.tones[i] == SandShape.Tone.HOLLOW
			made.tones.append(SandShape.Tone.BODY if hollow else whole.tones[i])
	_made[key] = made
	return made


## モチーフの片側だけ(割れる・開く像)。`way` が-1なら左、1なら右。
static func half(card: CardData, way: float) -> SandShape:
	return part(card, "half%d" % signf(way), func(at: Vector2) -> bool: return at.x * way >= 0.0)


## モチーフの線だけ。抜きの所を空けて、後ろの駒を透かす(檻・格子)。
static func lattice(card: CardData) -> SandShape:
	var key := "lattice|" + card.id
	if _made.has(key):
		return _made[key]
	var whole := SandShape.of(card)
	var made := SandShape.new(load(SandShape.MOTIF % card.id), whole.cells)
	made.points.clear()
	made.tones.clear()
	for i in whole.points.size():
		if whole.tones[i] != SandShape.Tone.HOLLOW:
			made.points.append(whole.points[i])
			made.tones.append(whole.tones[i])
	_made[key] = made
	return made


## モチーフのうち `keeps` が真を返す所だけの像。`trimmed()` と違って、内側の抜きは残す。`key` は同じカードの中で分ける名前。
static func part(card: CardData, key: String, keeps: Callable) -> SandShape:
	var name := "part|%s|%s" % [card.id, key]
	if _made.has(name):
		return _made[name]
	var whole := SandShape.of(card)
	var made := SandShape.new(load(SandShape.MOTIF % card.id), whole.cells)
	made.points.clear()
	made.tones.clear()
	for i in whole.points.size():
		if keeps.call(whole.points[i]):
			made.points.append(whole.points[i])
			made.tones.append(whole.tones[i])
	_made[name] = made
	return made


## 式で決める形。`inside` は高さを1とした位置を受け、像の内側なら真を返す。
## `open` なら、囲まれた内側の抜きを粒で埋めない(輪・泡)。
static func cut(key: String, cells: int, inside: Callable, open := false) -> SandShape:
	if _made.has(key):
		return _made[key]
	var image := Image.create_empty(cells, cells, false, Image.FORMAT_RGBA8)
	for y in cells:
		for x in cells:
			var at := (Vector2(x + 0.5, y + 0.5) / cells) - Vector2(0.5, 0.5)
			image.set_pixel(x, y, Color(1, 1, 1, 1.0 if inside.call(at) else 0.0))
	var made := SandShape.new(ImageTexture.create_from_image(image), cells)
	if open:
		made = _hollowed(made)
	_made[key] = made
	return made


static func _hollowed(shape: SandShape) -> SandShape:
	for i in range(shape.points.size() - 1, -1, -1):
		if shape.tones[i] == SandShape.Tone.HOLLOW:
			shape.points.remove_at(i)
			shape.tones.remove_at(i)
	return shape


static func disc() -> SandShape:
	return cut("disc", SandShape.COARSE, func(at: Vector2) -> bool: return at.length() < 0.48)


## 泡・輪。
static func hoop(thick := 0.10) -> SandShape:
	return cut(
		"hoop%.2f" % thick,
		SandShape.FINE,
		func(at: Vector2) -> bool: return at.length() < 0.48 and at.length() > 0.48 - thick,
		true
	)


## 立てた棒(針・柄・杭)。
static func bar(width := 0.10) -> SandShape:
	return cut(
		"bar%.2f" % width,
		SandShape.FINE,
		func(at: Vector2) -> bool: return absf(at.x) < width * 0.5
	)


## 尖った杭・穂先・棘。上が先。
static func thorn(width := 0.26) -> SandShape:
	return cut(
		"thorn%.2f" % width,
		SandShape.FINE,
		func(at: Vector2) -> bool: return absf(at.x) < width * 0.5 * (at.y + 0.5)
	)


## 硬貨。まん中に四角い穴。
static func coin() -> SandShape:
	return cut(
		"coin",
		SandShape.COARSE,
		func(at: Vector2) -> bool: return at.length() < 0.48 and maxf(absf(at.x), absf(at.y)) > 0.10
	)


## 平たい石。
static func slab() -> SandShape:
	return cut(
		"slab",
		SandShape.FINE,
		func(at: Vector2) -> bool:
			var lean := at.y + at.x * 0.08
			return pow(absf(at.x) * 2.05, 2.4) + pow(absf(lean) * 5.2, 2.2) < 1.0
	)


## 引いた札の形。引く効果の砂は、この札になって山札へ飛ぶ。
static func slip() -> SandShape:
	var key := "slip"
	if not _made.has(key):
		_made[key] = SandShape.new(ImageTexture.create_from_image(_slip_image()), SandShape.FINE)
	return _made[key]


static func _slip_image() -> Image:
	var cells := SandShape.FINE
	var image := Image.create_empty(cells, cells, false, Image.FORMAT_RGBA8)
	var middle := Vector2.ONE * cells * 0.5
	var half := SLIP_HALF * cells
	var line := SLIP_LINE * cells
	for y in cells:
		for x in cells:
			var inside := half - (Vector2(x + 0.5, y + 0.5) - middle).abs()
			var edge := minf(inside.x, inside.y)
			var on_line := edge > line and edge < line * 1.7
			image.set_pixel(x, y, Color(1, 1, 1, 0.0 if edge < 0.0 or on_line else 1.0))
	return image


## 器そのものの形。器の絵は頼んでから出来上がるため、まだ空のうちに拾った形は控えない。
static func vessel(card: CardData) -> SandShape:
	var key := "vessel|" + card.id
	if _made.has(key):
		return _made[key]
	var made := SandShape.new(vessel_picture(card), SandShape.FINE)
	if not made.points.is_empty():
		_made[key] = made
	return made


static func vessel_picture(card: CardData) -> Texture2D:
	return HourglassArt.texture(card.art_key(), HourglassArt.State.UPRIGHT, StillBaker.Rank.LATER)
