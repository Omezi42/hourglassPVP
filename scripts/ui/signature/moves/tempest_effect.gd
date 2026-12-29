extends SandPlay
## 砂塵嵐(GameDesign.md 9章): 盤面の端から厚い砂の壁が相手の列を横殴りに吹き抜け、
## 通り過ぎた駒から順に砂が散って、列の足元に砂ぼこりが残る


func _init() -> void:
	hit = .62
	total = .84


func open() -> void:
	var order := in_order()
	var left := base(order[0], -330)
	var right := base(order[-1], 260)
	var path := span(left, right)
	arrive_as(path, 0.10, 0.52)
	var wall := {
		"area": Vector2(70, 84), "wild": Vector2(260, 90), "life": 0.36, "fall": 0.05, "size": 3.6
	}
	var high := Vector2(0, -78) * zoom
	trace(
		func(k: float) -> Vector2: return left.lerp(right, k) + high,
		0.08,
		0.54,
		720,
		Vector2(560, 10),
		wall
	)
	trace(
		func(k: float) -> Vector2: return left.lerp(right, k),
		0.10,
		0.54,
		260,
		Vector2(420, -120),
		{
			"hue": dust(left),
			"area": Vector2(60, 6),
			"wild": Vector2(240, 120),
			"floor": left.y + 6.0,
			"size": 4.4,
			"life": 0.5
		}
	)
	for i in 3:
		var lane := Vector2(0, -36 - 46 * i) * zoom
		var curl := actor(74.0 - 12.0 * i, left + lane, {"source": left + lane})
		(
			curl
			. at(0.06 * i)
			. form(0.14)
			. at(0.08 + 0.04 * i)
			. fly(right + lane, 0.50, SandActor.EVEN)
			. meanwhile()
			. spin(16.0, 0.50)
			. crumble(0.14)
		)
