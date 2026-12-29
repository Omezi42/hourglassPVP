extends SandPlay
## オベリスクの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の尖塔がせり上がって陽が昇り、
## 頂から砂の光が相手の駒それぞれへ左から順に放たれる


func _init() -> void:
	hit = .36
	total = .58
	up = 150.0


func sound() -> int:
	return SoundBank.Sfx.SIG_OBELISK


func open() -> void:
	arrive_in_turn(0.26)
	var tower := actor(112.0, near(0, 50), {"pivot": Vector2(0, 0.42), "source": from})
	(
		tower
		. size(Vector2(1.0, 0.1), 0.0)
		. form(0.08)
		. meanwhile()
		. size(Vector2.ONE, 0.14, SandActor.OUT)
		. at(0.38)
		. crumble(0.20, Vector2.ZERO, 60.0)
	)
	var peak := near(-6, 112)
	puff(
		peak,
		0.12,
		30,
		Vector2(0, -40),
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(220, 220), "fall": 0.1, "life": 0.24}
	)
	for i in targets.size():
		trace(
			span(peak, targets[i]),
			arrival(i) - 0.10,
			0.10,
			90,
			Vector2.ZERO,
			{
				"area": Vector2(3, 3),
				"wild": Vector2(16, 16),
				"life": 0.18,
				"fall": 0.0,
				"size": 3.8,
				"hue": [Color.WHITE, colors[0], colors[1]]
			}
		)
