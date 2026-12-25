extends SandPlay
## アイオーンの効果(GameDesign.md 9章): 設置で、駒の足元に砂の∞が寝て流れ、そこから砂の輪が渦を描い
## て盤面へ広がり、輪が通った駒から順に返る


func _init() -> void:
	hit = .72
	total = .94


func open() -> void:
	arrive_in_turn(0.26, true)
	var loop := actor(190.0, foot, {"source": from, "flat": 0.4})
	loop.form(0.14).at(0.12).grow(1.3, 0.40, SandActor.OUT).at(0.50).crumble(
		0.26, Vector2.ZERO, 0.0
	)
	for arm in 3:
		trace(
			spiral(foot, TAU * arm / 3.0, 2.0, reach() * 1.05),
			0.20,
			0.54,
			360,
			Vector2(0, -40),
			{
				"area": Vector2(10, 5),
				"wild": Vector2(50, 40),
				"fall": 0.1,
				"size": 3.6,
				"life": 0.34
			}
		)
	ripple(foot, 200.0, 0.22)
