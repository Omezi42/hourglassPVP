extends SandPlay
## アンフォラの効果(GameDesign.md 9章): 余砂で、小山の上に砂の壺が現れ、まん中から左右に割れて、
## こぼれた油が左の駒から順に弧を描いて注がれ、届いた駒から明るい波紋が広がる


func _init() -> void:
	hit = .40
	total = .62


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	arrive_in_turn(0.30)
	var oil := hues(UiPalette.OLIVE_OIL)
	var stand := foot + Vector2(0, -6) * zoom
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var shard := actor(
			112.0, stand, {"shape": forms()[i], "source": foot, "pivot": Vector2(0, 0.46)}
		)
		(
			shard
			. form(0.12)
			. at(0.12)
			. shake(Vector2(2, 0), 3.0, 0.05)
			. at(0.17)
			. turn(way * 1.1, 0.16, SandActor.IN)
			. at(0.30)
			. crumble(0.24, Vector2(way * 50.0, 0), 70.0)
		)
	puff(near(0, 0), 0.18, 60, Vector2(0, -120), {"hue": oil, "wild": Vector2(260, 180)})
	for i in targets.size():
		flow(
			near(0, 0),
			over(i, 30),
			0.17,
			arrival(i) - 0.17,
			110,
			70.0,
			{"hue": oil, "area": Vector2(14, 20), "spread": Vector2(16, 6), "lag": 0.4, "size": 4.0}
		)
		jet(
			over(i, 30),
			arrival(i) - 0.02,
			0.10,
			40,
			Vector2(0, 160),
			{"hue": oil, "area": Vector2(22, 4), "wild": Vector2(50, 50), "floor": base(i).y + 4.0}
		)
