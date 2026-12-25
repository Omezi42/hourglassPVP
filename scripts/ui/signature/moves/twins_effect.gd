extends SandPlay
## ツインズの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のさくらんぼが揺れ、2つの実が左右に離れて
## 、片方は空いたくぼみへ山なりに跳び、もう片方は駒へ落ちる


func _init() -> void:
	hit = .72
	total = .94
	up = 140.0


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var top := near(0, 124)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var fruit := actor(
			98.0, top, {"shape": forms()[i], "source": from, "pivot": Vector2(-0.04, -0.4)}
		)
		fruit.form(0.14).at(0.10).sway(0.3, 1.5, 0.26).at(0.36).turn(
			-way * 0.5, 0.08, SandActor.OUT
		)
		if (way < 0.0) == (side_of(0) < 0.0):
			(
				fruit
				. at(0.44)
				. fly(over(0, 30), 0.28, SandActor.SOFT, 46.0)
				. meanwhile()
				. turn(way * 2.0, 0.28)
				. crumble(0.12, Vector2.ZERO, 90.0)
			)
			tail(fruit, 0.44, 0.28, 110)
		else:
			fruit.at(0.46).fly(near(0, 40), 0.18, SandActor.IN).crumble(0.12, Vector2.ZERO, 90.0)
	puff(near(0, 100), 0.42, 24, Vector2.ZERO, {"wild": Vector2(220, 180), "life": 0.26})
	puff(
		base(0),
		0.72,
		40,
		Vector2(0, -110),
		{
			"hue": dust(base(0)),
			"area": Vector2(30, 4),
			"wild": Vector2(200, 70),
			"floor": base(0).y + 5.0
		}
	)
