extends SandPlay
## フレアの効果(GameDesign.md 9章): 設置で、駒の頭上から砂のロケットが打ち上がって弾け、
## 火の筋が自分の体力の溝と、味方の駒それぞれへ降りそそぐ


func _init() -> void:
	hit = .62
	total = .84
	up = 156.0


func open() -> void:
	arrive_in_turn(0.54)
	var high := near(0, 138)
	if style == CardEnums.EffectVisualStyle.STRIKE or feet[0] == Vector2.INF:
		var rocket := actor(66.0, near(0, 40), {"source": from, "turn": -PI * 0.25})
		(
			rocket
			. form(0.12)
			. at(0.08)
			. shake(Vector2(3, 0), 4.0, 0.08)
			. at(0.14)
			. fly(high, 0.16, SandActor.IN)
			. size(Vector2(1.4, 1.4), 0.03)
			. meanwhile()
			. crumble(0.06, Vector2.ZERO, 0.0)
		)
		tail(
			rocket,
			0.12,
			0.18,
			130,
			{"hue": fire(), "area": Vector2(6, 10), "wild": Vector2(50, 60)}
		)
	puff(
		high,
		0.30,
		90,
		Vector2(0, -20),
		{
			"hue": [Color.WHITE, UiPalette.FUSE_SPARK, colors[0]],
			"wild": Vector2(560, 460),
			"life": 0.4,
			"fall": 0.4
		}
	)
	for i in targets.size():
		trace(
			span(high, targets[i], -70.0),
			0.32,
			arrival(i) - 0.32,
			170,
			Vector2(0, 20),
			{
				"hue": fire(),
				"area": Vector2(5, 5),
				"wild": Vector2(36, 36),
				"fall": 0.1,
				"size": 3.6,
				"life": 0.36
			}
		)
