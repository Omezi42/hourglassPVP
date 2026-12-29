extends SandPlay
## レガシーの効果(GameDesign.md 9章): 余砂で、小山の上に砂の巻物がするすると広がり、
## 書かれた砂の筋が味方の駒それぞれへ流れて、届いた駒から明るい波紋が広がる


func _init() -> void:
	hit = .52
	total = .84


func open() -> void:
	arrive_in_turn(0.42)
	var hang := near(0, 40)
	var scroll := actor(112.0, hang, {"source": foot})
	scroll.size(Vector2(0.12, 1.0), 0.0).form(0.14).at(0.08).size(Vector2.ONE, 0.18, SandActor.OUT)
	scroll.at(0.46).size(Vector2(0.1, 0.9), 0.20, SandActor.IN).meanwhile().crumble(
		0.26, Vector2.ZERO, 50.0
	)
	for row in 3:
		trace(
			span(
				hang + Vector2(-18, row * 14 - 14) * zoom, hang + Vector2(40, row * 14 - 14) * zoom
			),
			0.14 + 0.03 * row,
			0.12,
			24,
			Vector2.ZERO,
			{
				"hue": [Color.WHITE],
				"area": Vector2(2, 1),
				"life": 0.2,
				"fall": 0.0,
				"wild": Vector2(6, 6)
			}
		)
	for i in targets.size():
		flow(
			hang,
			over(i, 30),
			0.22,
			arrival(i) - 0.20,
			90,
			60.0,
			{"area": Vector2(30, 24), "size": 3.4}
		)
