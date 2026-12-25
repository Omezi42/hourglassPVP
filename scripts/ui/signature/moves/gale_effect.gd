extends SandPlay
## ゲイルの効果(GameDesign.md 9章): 設置で、砂の竜巻が相手の列を左から右へ渡り、
## 足元の砂を巻き上げながら、通り過ぎた駒から順に砂が散る


func _init() -> void:
	hit = .60
	total = .82


func open() -> void:
	var order := in_order()
	var left := base(order[0], -150)
	var right := base(order[-1], 130)
	arrive_as(span(left, right), 0.14, 0.50)
	var storm := whirl(640, left, 164.0, Vector2(18, 72), 3.2)
	storm.size(Vector2(0.6, 0.3), 0.0).form(0.16).meanwhile().size(Vector2.ONE, 0.18, SandActor.OUT)
	storm.at(0.12).fly(right, 0.52, SandActor.EVEN).at(0.14).sway(0.12, 2.5, 0.50).at(0.64).crumble(
		0.18, Vector2(60, -30), 0.0
	)
	trace(
		span(left, right),
		0.12,
		0.52,
		260,
		Vector2(60, -190),
		{
			"hue": dust(left),
			"area": Vector2(26, 5),
			"wild": Vector2(260, 130),
			"floor": left.y + 6.0,
			"size": 4.0,
			"life": 0.5
		}
	)
