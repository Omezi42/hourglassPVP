extends SandPlay
## ひとつまみ(GameDesign.md 9章): 対象の真上に砂の指先が2本現れて砂をひとつまみし、
## 指が開くとこぼれた砂が対象へさらさら降りて、明るい波紋が広がる


func _init() -> void:
	hit = .62
	total = .94


func forms() -> Array:
	return [
		SandForms.part(card, "left", func(at: Vector2) -> bool: return at.y < -0.12 and at.x < 0.0),
		SandForms.part(
			card, "right", func(at: Vector2) -> bool: return at.y < -0.12 and at.x >= 0.0
		)
	]


func open() -> void:
	var hold := Vector2(over(0, 0).x, crest(0, 86).y)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var finger := actor(
			180.0,
			hold + Vector2(way * 26.0, -6) * zoom,
			{"shape": forms()[i], "source": from, "pivot": Vector2(0, -0.12)}
		)
		finger.form(0.20).at(0.18).fly(hold + Vector2(way * 1.0, 0) * zoom, 0.12, SandActor.OUT)
		(
			finger
			. at(0.32)
			. by(Vector2(way * 6.0, 0), 0.05)
			. by(Vector2(way * -6.0, 0), 0.05)
			. at(0.42)
			. by(Vector2(way * 20.0, -6), 0.12, SandActor.OUT)
		)
		finger.at(0.60).crumble(0.24, Vector2.ZERO, 60.0)
	puff(hold, 0.30, 16, Vector2(0, -20), {"wild": Vector2(60, 50), "fall": 0.2})
	jet(
		hold,
		0.42,
		0.22,
		130,
		Vector2(0, 90),
		{
			"area": Vector2(8, 3),
			"wild": Vector2(50, 40),
			"floor": base(0).y + 4.0,
			"size": 3.4,
			"life": 0.6
		}
	)
