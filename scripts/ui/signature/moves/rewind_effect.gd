extends SandPlay
## 巻き戻し(GameDesign.md 9章): 対象の頭上に砂の巻き戻しの盤が現れ、逆回りに2周しながら砂粒を足元か
## ら吸い上げ、止まったところで明るい波紋が広がる


func _init() -> void:
	hit = .76
	total = 1.06


func open() -> void:
	var hang := crest(0, 78)
	var dial := actor(92.0, hang, {"source": from})
	dial.form(0.20).at(0.18).spin(-TAU * 2.0, 0.54, SandActor.SOFT).at(0.76).crumble(
		0.28, Vector2.ZERO, 70.0
	)
	trace(
		round_path(hang, Vector2(50, 50), 0.0, -2.0),
		0.20,
		0.50,
		150,
		Vector2.ZERO,
		{"wild": Vector2(30, 30), "life": 0.26, "fall": 0.1}
	)
	for i in 2:
		trace(
			span(base(0), hang + Vector2(0, 18) * zoom),
			0.24 + 0.24 * i,
			0.24,
			80,
			Vector2(0, -60),
			{"area": Vector2(9, 5), "wild": Vector2(26, 30), "life": 0.28, "fall": 0.0, "size": 3.6}
		)
