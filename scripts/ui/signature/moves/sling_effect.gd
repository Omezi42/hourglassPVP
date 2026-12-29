extends SandPlay
## スリングの効果(GameDesign.md 9章): 設置で、駒の頭上で小石が砂の紐に引かれて2周振り回され、
## 放たれて弧を描き、狙った相手に当たって砂がはじける


func _init() -> void:
	hit = .64
	total = .86
	up = 140.0


func forms() -> Array:
	return [SandForms.disc()]


func open() -> void:
	var hub := near(0, 92)
	var swing := round_path(hub, Vector2(60, 26), PI * 0.5, 2.0)
	var stone := actor(28.0, hub, {"shape": forms()[0], "source": from})
	stone.form(0.10).at(0.0)
	for i in 24:
		stone.fly(swing.call(ease((i + 1) / 24.0, 1.5)), 0.42 / 24.0, SandActor.EVEN)
	stone.fly(targets[0], 0.22, SandActor.EVEN, 40.0).crumble(0.06)
	trace(
		swing,
		0.04,
		0.38,
		170,
		Vector2.ZERO,
		{"area": Vector2(3, 3), "wild": Vector2(10, 10), "fall": 0.0, "life": 0.14}
	)
	for i in 12:
		var k := (i + 1) / 13.0
		trace(
			span(hub, swing.call(ease(k, 1.5))),
			0.42 * k,
			0.03,
			14,
			Vector2.ZERO,
			{"area": Vector2(1, 1), "wild": Vector2(4, 4), "fall": 0.0, "life": 0.07, "size": 2.4}
		)
	tail(stone, 0.42, 0.22, 110, {"area": Vector2(8, 8)})
