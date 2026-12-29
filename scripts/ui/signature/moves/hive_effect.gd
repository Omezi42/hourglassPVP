extends SandPlay
## ハイヴの効果(GameDesign.md 9章): 被弾で、駒の頭上に砂の蜂の巣が現れて震え、巣穴から砂の蜂が1匹飛
## び出して揺れながら空いたくぼみへ向かい、降り立ったところでモートが現れる


func _init() -> void:
	hit = .70
	total = 1.02
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), motif("swarm", SandShape.COARSE)]


func open() -> void:
	var hang := near(0, 90)
	var comb := actor(96.0, hang, {"source": from})
	comb.form(0.14).at(0.12).shake(Vector2(3, 2), 6.0, 0.22).at(0.50).crumble(
		0.32, Vector2.ZERO, 70.0
	)
	var bee := actor(40.0, hang, {"shape": forms()[1], "flip": side_of(0) < 0.0})
	var goal := base(0) + Vector2(0, -14) * zoom
	bee.at(0.24).form(0.06).at(0.28)
	for i in 6:
		var k := (i + 1) / 6.0
		bee.fly(
			hang.lerp(goal, k) + Vector2(0, (22 if i % 2 == 0 else -22) * (1.0 - k)) * zoom,
			0.07,
			SandActor.SOFT
		)
	bee.crumble(0.10)
	bee.at(0.28).flap(8, 0.42, 0.7)
	tail(bee, 0.28, 0.42, 90, {"area": Vector2(4, 4), "life": 0.3})
	puff(
		base(0),
		0.68,
		30,
		Vector2(0, -110),
		{"hue": dust(base(0)), "floor": base(0).y + 4.0, "area": Vector2(18, 3)}
	)
