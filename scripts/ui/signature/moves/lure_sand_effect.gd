extends SandPlay
## 誘い砂(GameDesign.md 9章): 離した位置に砂の磁石が現れて口を相手の駒へ向け、駒の砂を2度引き寄せ、
## 3度目に強く引くと赤い砂の糸が巻きついて駒が寝返り、波紋が回る


func _init() -> void:
	hit = .90
	total = 1.12


func forms() -> Array:
	return [SandForms.part(card, "magnet", func(at: Vector2) -> bool: return at.x + at.y > -0.42)]


func open() -> void:
	var aim := from.angle_to_point(targets[0]) + PI * 0.75
	var iron := actor(110.0, from, {"shape": forms()[0]})
	iron.form(0.16).at(0.12).turn(wrapf(aim, -PI, PI), 0.14, SandActor.OVER)
	var pull := from.direction_to(targets[0])
	var mouth := from + pull * 56.0 * zoom
	for i in 3:
		var beat := 0.28 + 0.18 * i
		iron.at(beat).by(pull * -(8.0 + 6.0 * i), 0.06, SandActor.OUT).by(
			pull * (8.0 + 6.0 * i), 0.10
		)
		flow(
			over(0, 0),
			mouth,
			beat,
			0.24,
			80 + 60 * i,
			0.0,
			{"area": Vector2(36, 44), "spread": Vector2(20, 12), "lag": 0.3, "size": 3.6}
		)
		line(
			span(over(0, 40 - 40 * i, -50), over(0, 40 - 40 * i, 50), 12.0),
			beat,
			0.06,
			0.12,
			60,
			{"size": 2.8}
		)
	line(
		round_path(over(0, 0), Vector2(58, 20), 0.0, 2.5),
		0.72,
		0.18,
		0.14,
		200,
		{"hue": hues(UiPalette.SIGNAL_RED), "size": 3.2}
	)
	iron.at(0.88).crumble(0.22, Vector2.ZERO, 70.0)
