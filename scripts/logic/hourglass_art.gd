class_name HourglassArt
extends RefCounted
## 動かない器の絵を配る(Architecture.md 10.19節)。一覧・図鑑・演出など、器を1枚の絵として使うところの窓口。
## 場の駒のように砂が動くものは `HourglassVessel` を置く。

enum State { UPRIGHT, FALLING, FALLEN }

## 3状態の砂(上の部屋・下の部屋)。`State` の並び。
const STATE_SAND: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(0.5, 0.5), Vector2(0.12, 0.88)]
## 設計図の何倍で焼くか。
const STILL_SCALE := 0.5


## その器の1状態。砂術は null。
static func texture(art_id: String, state: int, rank := StillBaker.Rank.NOW) -> Texture2D:
	if not HourglassForms.has_vessel(art_id):
		return null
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


## その器の砂の色。
static func accent_color(art_id: String) -> Color:
	return HourglassForms.sand_color(art_id)
