extends SandPlay
## 写し砂(GameDesign.md 9章): 離した位置から砂の判子が弧を描いて空いたくぼみの上へ飛び、
## どんと押されて砂が左右へ跳ね、持ち上がった下に写しが残る


func _init() -> void:
	hit = .46
	total = .68


func open() -> void:
	var stamp := actor(112.0, from, {"pivot": Vector2(0, 0.4)})
	(
		stamp
		. form(0.14)
		. at(0.12)
		. fly(base(0) + Vector2(0, -96) * zoom, 0.20, SandActor.SOFT, 40.0)
		. meanwhile()
		. turn(-0.2, 0.10)
		. turn(0.0, 0.10)
	)
	(
		stamp
		. at(0.38)
		. fly(base(0), 0.08, SandActor.IN)
		. size(Vector2(1.12, 0.84), 0.03)
		. size(Vector2.ONE, 0.05)
		. at(0.54)
		. by(Vector2(0, -40), 0.10, SandActor.OUT)
		. meanwhile()
		. crumble(0.14, Vector2.ZERO, 40.0)
	)
	for way: float in [-1.0, 1.0]:
		puff(
			base(0, way * 30.0),
			0.46,
			40,
			Vector2(way * 260.0, -120),
			{"hue": dust(base(0)), "wild": Vector2(160, 90), "floor": base(0).y + 5.0, "size": 4.0}
		)
	line(round_path(base(0), Vector2(50, 16)), 0.46, 0.04, 0.18, 110)
