extends SandPlay
## 砂占い(GameDesign.md 9章): 離した位置に砂の水晶玉が浮かび、中で砂が渦を巻いてから澄みきり、
## 玉から札が1枚抜けて自分の山札へ飛ぶ


func _init() -> void:
	hit = .55
	total = .77


func open() -> void:
	var ball := actor(116.0, from)
	ball.form(0.16).at(0.30).grow(1.10, 0.05, SandActor.OUT).grow(1.0, 0.07).at(0.48).crumble(
		0.26, Vector2.ZERO, 60.0
	)
	var core := from + Vector2(0, -12) * zoom
	trace(
		round_path(core, Vector2(30, 28), 0.0, 2.5),
		0.08,
		0.24,
		170,
		Vector2.ZERO,
		{
			"hue": [Color.WHITE, colors[0], colors[1]],
			"area": Vector2(6, 6),
			"wild": Vector2(20, 20),
			"fall": 0.0,
			"life": 0.18
		}
	)
	puff(
		core,
		0.32,
		40,
		Vector2.ZERO,
		{"hue": [Color.WHITE], "wild": Vector2(360, 360), "fall": 0.0, "life": 0.22}
	)
	deal(core, 0.32, 0.23)
