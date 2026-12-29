extends SandPlay
## チャンピオンの効果(GameDesign.md 9章): 攻撃で相手を砕くたび、砂の月桂樹の枝が左右から弧を描いて駒
## の頭上で合わさり、冠になって光り、金の砂が降って明るい波紋が広がる


func _init() -> void:
	hit = .36
	total = .58
	up = 110.0


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var gold := hues(UiPalette.GOLD)
	var hang := near(0, 88)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var branch := actor(
			104.0,
			hang + Vector2(way * 70.0, 30) * zoom,
			{"shape": forms()[i], "source": from, "turn": way * 0.8}
		)
		(
			branch
			. form(0.08)
			. at(0.05)
			. fly(hang, 0.15, SandActor.OUT, 20.0)
			. meanwhile()
			. turn(0.0, 0.15, SandActor.OUT)
			. at(0.21)
			. grow(1.1, 0.04, SandActor.OUT)
			. grow(1.0, 0.06)
			. at(0.40)
			. crumble(0.18, Vector2.ZERO, 80.0)
		)
	puff(
		hang,
		0.20,
		36,
		Vector2(0, -30),
		{"hue": [Color.WHITE, gold[0]], "wild": Vector2(300, 220), "life": 0.26}
	)
	jet(
		hang,
		0.22,
		0.16,
		110,
		Vector2(0, 260),
		{
			"hue": gold,
			"area": Vector2(44, 8),
			"wild": Vector2(30, 60),
			"floor": foot.y + 4.0,
			"life": 0.42,
			"size": 3.6
		}
	)
