class_name HourglassArt
extends RefCounted
## 動かない器の絵を配る(Architecture.md 10.19節)。一覧・図鑑・演出など、器を1枚の絵として使うところの窓口。
## 場の駒のように砂が動くものは `HourglassVessel` を置く。

enum State { UPRIGHT, FALLING, FALLEN }

## 3状態の砂(上の部屋・下の部屋)。`State` の並び。
const STATE_SAND: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.5, 0.5), Vector2(0.12, 0.88)]
## 設計図の何倍で焼くか。
const STILL_SCALE := 0.5
## 形がまだ無いカードを仮に示す紋章の半径(絵の幅に対する比)。
const STAND_IN_RATIO := 0.4


## その器の1状態。砂術は null。形がまだ無いカードは紋章で仮に出す。
static func texture(art_id: String, state: int, rank := StillBaker.Rank.NOW) -> Texture2D:
	if HourglassForms.has_vessel(art_id):
		return _still(art_id, state, rank)
	var card := CardLibrary.find_by_id(art_id)
	return _stand_in(card, rank) if card != null and not card.is_spell else null


## その器の砂の色。
static func accent_color(art_id: String) -> Color:
	return HourglassForms.sand_color(art_id)


static func _still(art_id: String, state: int, rank: StillBaker.Rank) -> Texture2D:
	var pixels := HourglassForms.BOX * STILL_SCALE
	return StillBaker.render(
		"still|%s|%d" % [art_id, state],
		Vector2i(pixels),
		func() -> Control:
			var vessel := HourglassVessel.new()
			vessel.show_form(art_id, pixels.y, pixels.y)
			vessel.pour(STATE_SAND[state].x, STATE_SAND[state].y)
			vessel.position = Vector2(pixels.x * 0.5, HourglassForms.FOOT_Y * STILL_SCALE)
			return vessel,
		rank
	)


static func _stand_in(card: CardData, rank: StillBaker.Rank) -> Texture2D:
	var pixels := HourglassForms.BOX * STILL_SCALE
	return StillBaker.render(
		"stand_in|%s" % card.id,
		Vector2i(pixels),
		func() -> Control:
			var seal := Control.new()
			var radius := pixels.x * STAND_IN_RATIO
			seal.draw.connect(SandMarks.seal.bind(seal, pixels * 0.5, radius, card))
			return seal,
		rank
	)
