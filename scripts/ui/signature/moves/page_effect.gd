extends SandPlay
## ページの効果(GameDesign.md 9章): 反転で、駒の頭上に砂の紙が現れて表裏にひらりとめくれ、
## めくれきったところで札になって自分の山札へ飛ぶ


func _init() -> void:
	hit = .68
	total = .90
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 88)
	for i in 2:
		var sheet := actor(
			94.0,
			hang + Vector2(5.0 * i, -4.0 * i) * zoom,
			{"source": from, "alpha": 0.6 if i == 0 else 1.0}
		)
		sheet.at(0.02 * i).form(0.20)
		if i == 0:
			sheet.at(0.44).crumble(0.22, Vector2.ZERO, 50.0)
			continue
		sheet.at(0.22).size(Vector2(0.06, 1.1), 0.10, SandActor.IN).size(
			Vector2(-1.0, 1.0), 0.12, SandActor.OUT
		)
		sheet.at(0.22).by(Vector2(-34, -16), 0.22).at(0.42).crumble(0.10, Vector2.ZERO, 0.0)
	trace(
		span(hang + Vector2(40, 20) * zoom, hang + Vector2(-50, -30) * zoom, -30.0),
		0.22,
		0.2,
		60,
		Vector2.ZERO,
		{"life": 0.3, "fall": 0.2, "wild": Vector2(50, 50)}
	)
	deal(hang + Vector2(-34, -16) * zoom, 0.44, 0.24)
