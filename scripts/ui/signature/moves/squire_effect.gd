extends SandPlay
## スクワイアの効果(GameDesign.md 9章): 設置で、駒から砂の剣が回りながら山なりに味方の駒へ飛び、
## 駒の脇の砂へ刃先から突き立って震え、足元から相手の側へ砂が走って明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64


func open() -> void:
	var goal := base(0, 62.0) + Vector2(0, 4) * zoom
	var sword := actor(104.0, from, {"source": from, "pivot": Vector2(0.44, 0.44)})
	(
		sword
		. form(0.10)
		. at(0.08)
		. fly(goal, 0.32, SandActor.EVEN, 90.0)
		. meanwhile()
		. spin(TAU + PI * 0.25, 0.32)
		. at(0.42)
		. sway(0.16, 3.0, 0.12)
		. at(0.54)
		. crumble(0.10, Vector2.ZERO, 70.0)
	)
	tail(sword, 0.08, 0.32, 110)
	puff(
		goal,
		0.41,
		40,
		Vector2(0, -170),
		{"hue": dust(base(0)), "wild": Vector2(180, 90), "floor": goal.y + 5.0, "size": 3.8}
	)
	for i in 2:
		var start := base(0, -26.0 + 52.0 * i)
		trace(
			span(start, start + Vector2(0, ahead() * 110.0) * zoom),
			0.42,
			0.16,
			80,
			Vector2(0, ahead() * 60.0),
			{"area": Vector2(4, 4), "wild": Vector2(26, 30), "fall": 0.0, "life": 0.3}
		)
