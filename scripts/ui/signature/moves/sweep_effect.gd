extends SandPlay
## スイープの効果(GameDesign.md 9章): 設置で、砂の大きな箒が相手の列を左から右へ掃き抜け、
## 穂先が通り過ぎた駒から順に砂が散る


func _init() -> void:
	hit = .56
	total = .78


func open() -> void:
	var order := in_order()
	var left := base(order[0], -110)
	var right := base(order[-1], 130)
	var path := span(left, right, -8.0)
	arrive_as(path, 0.16, 0.44)
	var broom := actor(158.0, left, {"pivot": Vector2(0.18, 0.34), "source": from, "turn": -0.5})
	broom.form(0.16).at(0.06).turn(0.30, 0.12).at(0.16).turn(-0.42, 0.44).at(0.16).fly(
		right, 0.44, SandActor.EVEN
	)
	broom.at(0.60).crumble(0.18, Vector2(80, 0), 30.0)
	var swept := {
		"hue": dust(left),
		"area": Vector2(26, 5),
		"wild": Vector2(190, 130),
		"floor": left.y + 6.0,
		"size": 4.0,
		"life": 0.5
	}
	trace(path, 0.16, 0.44, 240, Vector2(190, -150), swept)
