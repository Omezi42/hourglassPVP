extends SandPlay
## スクライブの効果(GameDesign.md 9章): 砂術に応えて、駒の頭上で砂の羽根ペンが一筆走り、
## 書かれた線が砂粒にほどけて駒へ降り、明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64
	up = 150.0


func forms() -> Array:
	return [motif("forger")]


func open() -> void:
	var stroke := func(k: float) -> Vector2:
		return near(-48.0 + 96.0 * k, 100.0 + sin(k * TAU * 1.5) * 11.0)
	line(
		stroke,
		0.08,
		0.18,
		0.05,
		110,
		{"hue": [Color.WHITE, colors[0]], "area": Vector2(2, 2), "size": 3.0}
	)
	var pen := actor(
		74.0, stroke.call(0.0), {"shape": forms()[0], "source": from, "pivot": Vector2(-0.44, 0.47)}
	)
	pen.form(0.09).at(0.08)
	for i in 9:
		pen.fly(stroke.call((i + 1) / 9.0), 0.02, SandActor.EVEN)
	pen.by(Vector2(16, -20), 0.08, SandActor.OUT).crumble(0.16, Vector2.ZERO, 40.0)
	jet(
		near(0, 98),
		0.28,
		0.10,
		90,
		Vector2(0, 190),
		{"area": Vector2(46, 5), "wild": Vector2(24, 40), "floor": foot.y + 4.0, "life": 0.5}
	)
