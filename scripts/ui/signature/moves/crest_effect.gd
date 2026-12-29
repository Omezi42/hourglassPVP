extends SandPlay
## クレストの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の王冠の紋が現れて尖りが左から順に光り、
## そろったところで対象の真上へ飛んで打ち下ろされ、対象が砕ける


func _init() -> void:
	hit = .64
	total = .86
	up = 150.0


func open() -> void:
	var hang := near(0, 88)
	var crest := actor(112.0, hang, {"source": from})
	crest.form(0.18).at(0.18).shake(Vector2(0, 3), 3.0, 0.16)
	crest.at(0.36).fly(over(0, 52), 0.16, SandActor.SOFT, 20.0).at(0.54).fly(
		over(0, -6), 0.10, SandActor.IN
	)
	crest.at(0.36).grow(1.25, 0.18).at(0.64).size(Vector2(1.5, 0.8), 0.06).at(0.64).crumble(
		0.20, Vector2.ZERO, 60.0
	)
	for i in 3:
		puff(
			hang + Vector2(-48 + 48 * i, -50 if i == 1 else -24) * zoom,
			0.16 + 0.06 * i,
			18,
			Vector2(0, -90),
			{"hue": [Color.WHITE, colors[0]], "wild": Vector2(120, 100), "life": 0.26, "size": 3.6}
		)
	tail(crest, 0.36, 0.28, 110, {"area": Vector2(40, 14)})
