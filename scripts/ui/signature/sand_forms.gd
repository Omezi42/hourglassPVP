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
