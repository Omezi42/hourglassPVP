extends SandPlay
## 崩落(GameDesign.md 9章): 対象の真上に砂の家が現れて重みで軋み、ひびから2つに割れて傾き、
## 崩れ落ちて対象を押し潰す


func _init() -> void:
	hit = .70
	total = .92


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var hang := over(0, 44)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var piece := actor(150.0, hang, {"shape": forms()[i], "source": from})
		(
			piece
			. form(0.28)
			. at(0.26)
			. shake(Vector2(3, 2), 6.0, 0.22)
			. at(0.48)
			. by(Vector2(way * 10.0, -4), 0.08)
			. meanwhile()
			. turn(way * 0.16, 0.08)
		)
		(
			piece
			. at(0.58)
			. by(Vector2(way * 8.0, 74), 0.12, SandActor.IN)
			. meanwhile()
			. turn(way * -0.3, 0.12)
			. at(0.70)
			. crumble(0.20, Vector2(way * 40.0, 0), 60.0)
		)
	flow(from, hang, 0.0, 0.24, 130, 40.0, {"spread": Vector2(70, 50)})
	line(
		jagged(hang + Vector2(4, -50) * zoom, hang + Vector2(-6, 60) * zoom, 8.0, 5),
		0.34,
		0.12,
		0.10,
		60,
		{"hue": [Color.WHITE], "size": 2.6}
	)
	puff(
		base(0),
		0.70,
		90,
		Vector2(0, -190),
		{
			"hue": dust(base(0)),
			"area": Vector2(50, 5),
			"wild": Vector2(460, 140),
			"floor": base(0).y + 5.0,
			"size": 4.2,
			"life": 0.5
		}
	)
