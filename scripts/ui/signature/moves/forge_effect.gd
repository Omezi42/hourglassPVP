extends SandPlay
## フォージの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の炉が現れて赤く灼け、
## 火の粉を上げながら傾いて、溶けた砂が細い筋になって対象へ注がれ、明るい波紋が広がる


func _init() -> void:
	hit = .66
	total = .98
	up = 160.0


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 94)
	var kiln := actor(98.0, hang, {"source": from})
	kiln.form(0.20).at(0.20).shake(Vector2(2, 2), 6.0, 0.16).at(0.32).turn(
		way * 0.85, 0.12, SandActor.OVER
	)
	kiln.at(0.64).crumble(0.30, Vector2.ZERO, 70.0)
	jet(
		near(0, 92),
		0.12,
		0.44,
		90,
		Vector2(0, -170),
		{
			"hue": fire(),
			"area": Vector2(18, 10),
			"wild": Vector2(130, 110),
			"fall": 0.3,
			"size": 3.0
		}
	)
	var lip := hang + Vector2(way * 40.0, 14.0) * zoom
	flow(
		lip,
		over(0, 44),
		0.38,
		0.28,
		240,
		30.0,
		{"hue": fire(), "area": Vector2(3, 3), "spread": Vector2(8, 6), "lag": 0.6, "size": 3.8}
	)
	puff(over(0, 44), 0.60, 40, Vector2(0, -120), {"hue": fire(), "wild": Vector2(260, 160)})
