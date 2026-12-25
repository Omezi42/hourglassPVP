extends SandPlay
## シェードの効果(GameDesign.md 9章): 余砂で、小山の足元に影のような砂の輪が広がり、
## 中から砂の影法師が身を起こして、裾を揺らしながら空いたくぼみへ滑り、沈むように消えて写しが立つ


func _init() -> void:
	hit = .76
	total = .98


func open() -> void:
	for i in 2:
		line(
			round_path(foot, Vector2(64 - 20 * i, 20 - 6 * i), PI * i, 1.0),
			0.02 + 0.06 * i,
			0.14,
			0.24,
			120,
			{"size": 3.6, "area": Vector2(5, 3)}
		)
	var ghost := actor(108.0, foot, {"source": foot, "pivot": Vector2(0, 0.46)})
	ghost.size(Vector2(1.1, 0.1), 0.0).at(0.10).form(0.12).meanwhile().size(
		Vector2.ONE, 0.20, SandActor.OUT
	)
	(
		ghost
		. at(0.34)
		. fly(base(0), 0.36, SandActor.SOFT, 14.0)
		. at(0.30)
		. sway(0.12, 3.0, 0.42)
		. at(0.72)
		. size(Vector2(1.15, 0.2), 0.12, SandActor.IN)
		. meanwhile()
		. crumble(0.18, Vector2.ZERO, 0.0)
	)
	tail(
		ghost,
		0.34,
		0.36,
		200,
		{"area": Vector2(40, 8), "wild": Vector2(50, 24), "fall": 0.2, "life": 0.4, "size": 3.6}
	)
