extends SandPlay
## 砕砂(GameDesign.md 9章): 対象の真上に砂の楔が現れて打ち込まれ、刺さった所からひびが四方へ走りきっ
## て、対象の表面から砂の破片がはじけ飛ぶ


func _init() -> void:
	hit = .50
	total = .72


func forms() -> Array:
	return [SandForms.thorn(0.34), SandShape.of(card)]


func open() -> void:
	var point := over(0, 16)
	var wedge := actor(
		104.0,
		over(0, 58),
		{"shape": forms()[0], "source": from, "turn": PI, "pivot": Vector2(0, -0.45)}
	)
	(
		wedge
		. at(0.0)
		. form(0.22)
		. at(0.20)
		. by(Vector2(0, -16), 0.08, SandActor.OUT)
		. fly(point, 0.08, SandActor.IN)
		. at(0.42)
		. crumble(0.18, Vector2.ZERO, 60.0)
	)
	flow(from, over(0, 90), 0.0, 0.20, 100, 40.0, {"spread": Vector2(16, 30)})
	puff(point, 0.36, 40, Vector2(0, -190), {"wild": Vector2(320, 160)})
	for i in 6:
		var way := Vector2.from_angle(TAU * (i + 0.3) / 6.0) * Vector2(62, 78) * zoom
		line(
			jagged(point, point + way, 8.0, 3),
			0.36,
			0.12,
			0.12,
			42,
			{"hue": [Color.WHITE, colors[0]], "size": 3.0}
		)
	var star := actor(150.0, over(0, 0), {"shape": forms()[1]})
	(
		star
		. grow(0.4, 0.0)
		. at(0.48)
		. form(0.02)
		. meanwhile()
		. grow(1.3, 0.16, SandActor.OUT)
		. meanwhile()
		. crumble(0.20, Vector2.ZERO, 40.0)
	)
