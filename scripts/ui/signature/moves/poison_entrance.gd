extends SandPlay
## ポイズンの登場(GameDesign.md 9章): 登場で、足元から紫の砂の泡が3つふくらんで昇り、
## はじけた飛沫が頭上で髑髏の顔になって、ほどけて降りかかる(毒砂の印)


func _init() -> void:
	hit = .30
	total = 1.11


func sound() -> int:
	return SoundBank.Sfx.SIG_POISON


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop()]


func open() -> void:
	var spots: Array[Vector2] = [Vector2(-44, 20), Vector2(38, 34), Vector2(-8, 12)]
	for i in spots.size():
		var born := 0.14 + 0.09 * i
		var tall := 92.0 + 22.0 * i
		var bubble := actor(34.0 + 8.0 * i, near(spots[i].x, spots[i].y), {"shape": forms()[1]})
		(
			bubble
			. at(born)
			. form(0.12)
			. meanwhile()
			. by(Vector2(12.0 - 12.0 * i, -tall), 0.32, SandActor.OUT)
			. crumble(0.10, Vector2.ZERO, 0.0)
		)
		puff(
			near(spots[i].x + 12.0 - 12.0 * i, spots[i].y + tall),
			born + 0.32,
			30,
			Vector2(0, -60),
			{"wild": Vector2(240, 200), "life": 0.36}
		)
	var skull := actor(78.0, near(0, 168), {"source": near(0, 110)})
	skull.at(0.56).form(0.20).sway(0.12, 1.0, 0.22).at(0.86).crumble(0.24, Vector2.ZERO, 120.0)
	ripple(from, 118.0, 0.30)
