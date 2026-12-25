extends SandPlay
## ヴィジョンの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の目が細い線から見開き、
## 瞳が光って、相手の駒それぞれへ光の筋が走り、届いた駒が砕ける


func _init() -> void:
	hit = .54
	total = .76
	up = 93.0


func open() -> void:
	arrive_in_turn(0.44)
	var hang := near(0, 88)
	var eye := actor(116.0, hang, {"source": from})
	(
		eye
		. size(Vector2(1.0, 0.08), 0.0)
		. form(0.12)
		. at(0.14)
		. size(Vector2(1.06, 1.12), 0.10, SandActor.OVER)
		. size(Vector2.ONE, 0.06)
		. at(0.54)
		. size(Vector2(1.0, 0.1), 0.10, SandActor.IN)
		. crumble(0.12, Vector2.ZERO, 50.0)
	)
	puff(
		hang,
		0.24,
		50,
		Vector2.ZERO,
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(300, 220), "life": 0.26, "fall": 0.0}
	)
	for i in targets.size():
		var leave := arrival(i) - 0.16
		trace(
			span(hang, over(i, 0)),
			leave,
			0.16,
			190,
			Vector2.ZERO,
			{
				"hue": [Color.WHITE, colors[0], colors[1]],
				"area": Vector2(5, 5),
				"wild": Vector2(24, 24),
				"fall": 0.0,
				"size": 3.8,
				"life": 0.24
			}
		)
