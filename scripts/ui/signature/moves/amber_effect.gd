extends SandPlay
## アンバーの効果(GameDesign.md 9章): 設置で、駒から琥珀色の砂の輪が盤面へ回りながら広がり、
## 届いた駒から順に琥珀の玉が足元からふくらんで駒を包み、少し止まってから砂に還る


func _init() -> void:
	hit = .62
	total = .84


func forms() -> Array:
	return [SandForms.disc(), SandShape.of(card)]


func open() -> void:
	arrive_in_turn(0.30, true)
	var gum := body()
	for arm in 2:
		trace(
			spiral(foot, PI * arm, 1.5, reach() * 1.05),
			0.08,
			0.50,
			250,
			Vector2(0, -50),
			{"hue": gum, "area": Vector2(10, 5), "wild": Vector2(40, 40), "size": 3.8, "life": 0.3}
		)
	var fly_in := actor(80.0, near(0, 0), {"shape": forms()[1], "source": from})
	fly_in.form(0.12).at(0.10).shake(Vector2(3, 1), 8.0, 0.20).at(0.32).crumble(
		0.20, Vector2.ZERO, 0.0
	)
	for i in targets.size():
		var bead := actor(
			134.0,
			base(i),
			{
				"shape": forms()[0],
				"source": base(i),
				"hue": gum,
				"pivot": Vector2(0, 0.46),
				"alpha": 0.6
			}
		)
		(
			bead
			. size(Vector2(0.8, 0.08), 0.0)
			. at(arrival(i) - 0.10)
			. form(0.06)
			. meanwhile()
			. size(Vector2.ONE, 0.16, SandActor.OUT)
			. at(minf(arrival(i) + 0.12, 0.66))
			. crumble(0.18, Vector2.ZERO, 40.0)
		)
