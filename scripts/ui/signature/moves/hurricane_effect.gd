extends SandPlay
## ハリケーンの効果(GameDesign.md 9章): 設置で、盤面の端から砂の大渦が砂の面を滑って相手の列の足元を
## 抜け、渦の上に来た駒から順に砂が一気に下へ吸い落とされる


func _init() -> void:
	hit = .75
	total = .97


func open() -> void:
	var order := in_order()
	var left := base(order[0], -240)
	var right := base(order[-1], 170)
	arrive_as(span(left, right), 0.12, 0.66)
	var eye := actor(330.0, left, {"source": left, "flat": 0.36})
	(
		eye
		. form(0.20)
		. at(0.0)
		. spin(TAU * 2.6, 0.92)
		. at(0.10)
		. fly(right, 0.68, SandActor.EVEN)
		. at(0.78)
		. crumble(0.18, Vector2.ZERO, 0.0)
	)
	trace(
		span(left, right),
		0.10,
		0.68,
		300,
		Vector2(-60, -100),
		{
			"hue": dust(left) + colors,
			"area": Vector2(120, 26),
			"wild": Vector2(260, 60),
			"size": 3.8,
			"life": 0.4
		}
	)
	for i in targets.size():
		jet(
			over(i, 60),
			arrival(i) - 0.10,
			0.20,
			150,
			Vector2(0, 330),
			{
				"area": Vector2(26, 14),
				"wild": Vector2(30, 80),
				"floor": base(i).y + 6.0,
				"size": 3.8,
				"life": 0.4
			}
		)
