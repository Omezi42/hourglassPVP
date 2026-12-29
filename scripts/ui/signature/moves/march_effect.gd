extends SandPlay
## マーチの効果(GameDesign.md 9章): 設置で、駒の足元から空いたくぼみへ砂の足跡が左右交互に1つずつ押
## され、届いたところでモートが現れる(1体ごと)


func _init() -> void:
	hit = .50
	total = .82


func open() -> void:
	var way := side_of(0)
	for i in 5:
		var k := (i + 1) / 6.0
		var spot := (
			foot.lerp(base(0), k)
			+ Vector2(0, 44.0 * sin(k * PI) + (9.0 if i % 2 == 0 else -9.0)) * zoom
		)
		var mark := actor(
			76.0,
			spot + Vector2(0, -26) * zoom,
			{"source": spot, "turn": way * PI * 0.5, "flip": i % 2 == 0}
		)
		(
			mark
			. size(Vector2(0.45, 1.0), 0.0)
			. at(0.05 + 0.075 * i)
			. form(0.05)
			. meanwhile()
			. fly(spot, 0.07, SandActor.IN)
			. at(0.50 + 0.03 * i)
			. crumble(0.20, Vector2.ZERO, 0.0)
		)
		puff(
			spot,
			0.12 + 0.075 * i,
			14,
			Vector2(0, -80),
			{
				"hue": dust(foot),
				"area": Vector2(12, 3),
				"wild": Vector2(120, 50),
				"floor": spot.y + 4.0
			}
		)
	ripple(base(0), 80.0, 0.46)
