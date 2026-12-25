extends SandPlay
## ポートレイトの効果(GameDesign.md 9章): 余砂で、小山の上に砂の額縁が立ち、砂が左から右へ走って人の
## 姿が描き上がると、額が山なりに空いたくぼみへ降りて砂が跳ねる


func _init() -> void:
	hit = .68
	total = .90
	up = 100.0


func open() -> void:
	var hang := near(0, 24)
	var frame := actor(108.0, hang, {"source": foot})
	frame.form(0.16)
	for i in 4:
		var y := 24.0 - 18.0 * i
		line(
			span(hang + Vector2(-34, y) * zoom, hang + Vector2(34, y) * zoom),
			0.14 + 0.05 * i,
			0.08,
			0.16,
			50,
			{"hue": hues(UiPalette.VELLUM), "size": 3.2}
		)
	(
		frame
		. at(0.40)
		. size(Vector2(1.08, 1.08), 0.05)
		. size(Vector2.ONE, 0.05)
		. at(0.46)
		. fly(over(0, -10), 0.22, SandActor.SOFT, 70.0)
		. size(Vector2(1.08, 0.9), 0.04)
		. crumble(0.16, Vector2.ZERO, 90.0)
	)
	tail(frame, 0.46, 0.22, 90)
	puff(
		base(0),
		0.68,
		50,
		Vector2(0, -140),
		{
			"hue": dust(base(0)),
			"area": Vector2(36, 4),
			"wild": Vector2(200, 80),
			"floor": base(0).y + 5.0
		}
	)
