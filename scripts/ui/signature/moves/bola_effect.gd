extends SandPlay
## ボーラの効果(GameDesign.md 9章): 設置で、駒の頭上で砂の分銅が2つ紐につながれて回り、
## 投げられて対象に絡みつき、輪を縮めて締め上げて砕く


func _init() -> void:
	hit = .80
	total = 1.02
	up = 150.0


func open() -> void:
	var hub := near(0, 96)
	var goal := over(0, 0)
	for i in 2:
		var phase_in := PI * i
		var ball := actor(40.0, hub, {"source": from})
		ball.form(0.12).at(0.0)
		for step in 20:
			var k := (step + 1) / 20.0
			ball.fly(
				hub + Vector2.from_angle(phase_in + TAU * 1.5 * k) * Vector2(54, 24) * zoom,
				0.018,
				SandActor.EVEN
			)
		for step in 8:
			var k := (step + 1) / 8.0
			ball.fly(
				(
					hub.lerp(goal, k)
					+ Vector2.from_angle(phase_in + TAU * (1.5 + 0.75 * k)) * Vector2(58, 34) * zoom
				),
				0.025,
				SandActor.EVEN
			)
		for step in 12:
			var k := (step + 1) / 12.0
			ball.fly(
				(
					goal
					+ (
						Vector2.from_angle(phase_in + TAU * (2.25 + 1.5 * k))
						* Vector2(80, 44)
						* (1.0 - 0.55 * k)
						* zoom
					)
				),
				0.02,
				SandActor.EVEN
			)
		ball.crumble(0.12)
		tail(
			ball,
			0.08,
			0.72,
			150,
			{"area": Vector2(4, 4), "wild": Vector2(10, 10), "fall": 0.0, "life": 0.13}
		)
	for i in 3:
		line(
			round_path(goal + Vector2(0, -26 + 26 * i) * zoom, Vector2(66, 16), 0.0, 1.0),
			0.56 + 0.04 * i,
			0.12,
			0.10,
			70,
			{"area": Vector2(2, 2), "size": 3.0}
		)
