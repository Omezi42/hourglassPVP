extends SandPlay
## 写し詠み(GameDesign.md 9章): 離した位置に砂の巻物が開いて詠み文字の行が1つ走り、
## そのすぐ下へ同じ行が左から右へなぞるように写されて、砂術が撃ち直される


func _init() -> void:
	hit = .40
	total = .62


func open() -> void:
	var scroll := actor(136.0, from)
	(
		scroll
		. size(Vector2(0.2, 1.0), 0.0)
		. form(0.10)
		. meanwhile()
		. size(Vector2.ONE, 0.14, SandActor.OUT)
		. at(0.42)
		. crumble(0.20, Vector2.ZERO, 50.0)
	)
	for row in 2:
		var y := -18.0 + 34.0 * row
		var text := {"hue": [Color.WHITE, colors[0]], "area": Vector2(2, 2), "size": 3.0}
		line(
			jagged(from + Vector2(-26, y) * zoom, from + Vector2(56, y) * zoom, 9.0, 9),
			0.08 + 0.16 * row,
			0.13,
			0.24 - 0.16 * row,
			90,
			text
		)
