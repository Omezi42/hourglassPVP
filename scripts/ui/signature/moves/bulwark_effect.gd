extends SandPlay
## 砂の壁(GameDesign.md 9章): 対象の手前に砂の積み石が下の段から順に落ちて積み上がり、
## 低い壁になったところで明るい波紋が広がって、駒の足元へ崩れて馴染む


func _init() -> void:
	hit = .40
	total = .72


func forms() -> Array:
	return [
		SandForms.part(card, "row3", func(at: Vector2) -> bool: return at.y > 0.12),
		SandForms.part(
			card, "row2", func(at: Vector2) -> bool: return at.y <= 0.12 and at.y > -0.13
		),
		SandForms.part(card, "row1", func(at: Vector2) -> bool: return at.y <= -0.13)
	]


func open() -> void:
	var seat := over(0, -14)
	var drop := over(0, 0).y - crest(0, 120).y
	for i in 3:
		var row := actor(
			168.0, seat - Vector2(0, drop * (0.6 + 0.2 * i)), {"shape": forms()[i], "source": from}
		)
		row.at(0.03 + 0.07 * i).form(0.10).at(0.10 + 0.08 * i).fly(seat, 0.11, SandActor.IN).shake(
			Vector2(0, 4), 1.0, 0.08
		)
		row.at(0.50).crumble(0.22, Vector2.ZERO, 60.0)
		puff(
			base(0, 0),
			0.21 + 0.08 * i,
			26,
			Vector2(0, -110),
			{
				"hue": dust(base(0)),
				"area": Vector2(50, 5),
				"wild": Vector2(200, 80),
				"floor": base(0).y + 5.0
			}
		)
