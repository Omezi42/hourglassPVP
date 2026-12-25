extends SandPlay
## ドールの効果(GameDesign.md 9章): 余砂で、小山から砂のくまの人形が跳ね上がり、
## くるりと宙返りしながら空いたくぼみへ跳んで着地し、ぽんと弾む


func _init() -> void:
	hit = .64
	total = .86
	up = 76.0


func open() -> void:
	var bear := actor(88.0, near(0, -30), {"source": foot, "pivot": Vector2(0, 0.1)})
	bear.form(0.16).at(0.12).size(Vector2(1.14, 0.8), 0.08, SandActor.IN).size(
		Vector2(0.92, 1.1), 0.05, SandActor.OUT
	)
	(
		bear
		. at(0.22)
		. fly(over(0, -38), 0.42, SandActor.EVEN, 110.0)
		. meanwhile()
		. spin(side_of(0) * TAU, 0.42, SandActor.SOFT)
		. meanwhile()
		. size(Vector2.ONE, 0.2)
	)
	(
		bear
		. at(0.64)
		. size(Vector2(1.2, 0.76), 0.04, SandActor.IN)
		. size(Vector2.ONE, 0.07, SandActor.OVER)
		. crumble(0.10, Vector2.ZERO, 60.0)
	)
	puff(
		foot,
		0.22,
		40,
		Vector2(0, -160),
		{"hue": dust(foot), "wild": Vector2(180, 90), "floor": foot.y + 5.0}
	)
	puff(
		base(0),
		0.64,
		40,
		Vector2(0, -90),
		{
			"hue": dust(base(0)),
			"area": Vector2(28, 4),
			"wild": Vector2(240, 70),
			"floor": base(0).y + 5.0
		}
	)
