extends SandPlay
## 砂の補給(GameDesign.md 9章): 離した位置に砂の袋が2つ並び、順に傾いて砂をこぼすと、
## こぼれた砂がそれぞれ札になって自分の山札へ続けて飛ぶ


func _init() -> void:
	hit = .70
	total = .92


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0), SandForms.slip()]


func open() -> void:
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var bag := actor(116.0, near(way * 14.0, 20), {"shape": forms()[i], "source": near(0, -40)})
		(
			bag
			. at(0.05 * i)
			. form(0.18)
			. at(0.18 + 0.10 * i)
			. turn(way * 0.9, 0.12, SandActor.OVER)
			. at(0.44 + 0.10 * i)
			. crumble(0.26, Vector2.ZERO, 70.0)
		)
		var mouth := near(way * 56.0, 44)
		jet(
			mouth,
			0.22 + 0.10 * i,
			0.16,
			60,
			Vector2(way * 40.0, 40),
			{"area": Vector2(6, 4), "wild": Vector2(50, 50)}
		)
		deal(mouth + Vector2(way * 12.0, 24) * zoom, 0.38 + 0.10 * i, 0.22)
		puff(deck(), 0.60 + 0.10 * i, 30, Vector2(0, -70), {"wild": Vector2(150, 90)})
