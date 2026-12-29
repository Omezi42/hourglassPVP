extends SandPlay
## クインテットの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の五芒星が描かれ、
## 五つの先に灯った玉が星といっしょに回ってから味方の駒それぞれへ飛び、明るい波紋が広がる


func _init() -> void:
	hit = .66
	total = .88
	up = 156.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var hang := near(0, 96)
	var star := actor(108.0, hang, {"source": from})
	star.form(0.20).at(0.16).spin(TAU * 0.6, 0.28, SandActor.IN).at(0.42).crumble(
		0.26, Vector2.ZERO, 60.0
	)
	for i in 5:
		var angle := -PI * 0.5 + TAU * i / 5.0
		var bead := actor(
			20.0,
			hang + Vector2.from_angle(angle) * 54.0 * zoom,
			{"shape": forms()[1], "hue": [Color.WHITE, colors[0], colors[1]]}
		)
		bead.at(0.06 + 0.02 * i).form(0.08).at(0.16)
		for step in 10:
			var k := (step + 1) / 10.0
			bead.fly(
				hang + Vector2.from_angle(angle + TAU * 0.6 * k * k) * 54.0 * zoom,
				0.028,
				SandActor.EVEN
			)
		bead.fly(over(i % targets.size(), 20), 0.22, SandActor.SOFT, 40.0).crumble(0.08)
		tail(bead, 0.30, 0.36, 60, {"area": Vector2(5, 5), "life": 0.3})
