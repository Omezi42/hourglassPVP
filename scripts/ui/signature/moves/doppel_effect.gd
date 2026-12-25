extends SandPlay
## ドッペルの効果(GameDesign.md 9章): 相手が砂時計を出すたび、駒の頭上に砂の人影が現れて二重にぶれ、
## 片方が抜け出して空いたくぼみへ山なりに飛び、着いたところに写しが立つ


func _init() -> void:
	hit = .68
	total = .90
	up = 122.0


func open() -> void:
	var hang := near(0, 90)
	var way := side_of(0)
	for i in 2:
		var shape := actor(100.0, hang, {"source": from, "alpha": 1.0 if i == 0 else 0.7})
		shape.form(0.16).at(0.16).shake(Vector2(3, 0), 4.0, 0.12)
		if i == 0:
			shape.at(0.66).crumble(0.22, Vector2.ZERO, 80.0)
			continue
		(
			shape
			. at(0.26)
			. by(Vector2(way * 40.0, 0), 0.14, SandActor.OUT)
			. at(0.42)
			. fly(over(0, 0), 0.26, SandActor.SOFT, 46.0)
			. meanwhile()
			. fade(1.0, 0.2)
			. crumble(0.14, Vector2.ZERO, 90.0)
		)
		tail(shape, 0.42, 0.26, 130, {"area": Vector2(20, 22)})
	puff(
		base(0),
		0.68,
		40,
		Vector2(0, -120),
		{
			"hue": dust(base(0)),
			"area": Vector2(30, 4),
			"wild": Vector2(200, 70),
			"floor": base(0).y + 5.0
		}
	)
