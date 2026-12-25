extends SandPlay
## リバーブの効果(GameDesign.md 9章): 返った駒から音の輪が砂の面へ広がり、ひと呼吸おいて対象の足元で
## 同じ輪が響き返したところで、対象が返る


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var horn := actor(80.0, near(0, 96), {"source": from, "flip": side_of(0) < 0.0})
	(
		horn
		. form(0.14)
		. at(0.14)
		. size(Vector2(1.2, 1.0), 0.05)
		. size(Vector2.ONE, 0.10, SandActor.OVER)
		. at(0.44)
		. crumble(0.28, Vector2.ZERO, 70.0)
	)
	for i in 2:
		ring(foot, (110.0 + 60.0 * i) * zoom, 0.16 + 0.08 * i)
		ring(base(0), (110.0 + 60.0 * i) * zoom, 0.38 + 0.08 * i)
		trace(
			span(near(side_of(0) * 40.0, 90 - 24 * i), over(0, 30 - 24 * i)),
			0.18 + 0.05 * i,
			0.22,
			60,
			Vector2.ZERO,
			{"area": Vector2(4, 16), "wild": Vector2(30, 30), "fall": 0.0, "life": 0.2}
		)
