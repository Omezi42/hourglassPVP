extends SandPlay
## ホールドの登場(GameDesign.md 9章): 登場で、駒の前へ砂の盾が3枚、左右と下から寄って重なり合い、
## 縁を光がひと回りしてから砂になって落ちる(守護の構えの印)


func _init() -> void:
	hit = .30
	total = 1.12


func sound() -> int:
	return SoundBank.Sfx.SIG_HOLD


func open() -> void:
	var middle := near(0, 78)
	var starts := [Vector2(-120, 0), Vector2(120, 0), Vector2(0, 70)]
	var ends := [Vector2(-34, 0), Vector2(34, 0), Vector2(0, 14)]
	for i in 3:
		var plate := actor(96.0 if i < 2 else 112.0, middle + starts[i] * zoom, {"source": from})
		(
			plate
			. at(0.26 + 0.06 * i)
			. form(0.14)
			. at(0.40 + 0.07 * i)
			. fly(middle + ends[i] * zoom, 0.12, SandActor.IN)
			. shake(Vector2(3, 0), 2.0, 0.08)
		)
		plate.at(0.88).crumble(0.24, Vector2.ZERO, 90.0)
		puff(
			middle + ends[i] * zoom,
			0.52 + 0.07 * i,
			26,
			Vector2(0, -40),
			{"wild": Vector2(260, 160), "life": 0.3}
		)
	trace(
		round_path(middle, Vector2(76, 62), -PI * 0.5, 1.0),
		0.68,
		0.20,
		100,
		Vector2.ZERO,
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(16, 16), "fall": 0.0, "life": 0.24}
	)
