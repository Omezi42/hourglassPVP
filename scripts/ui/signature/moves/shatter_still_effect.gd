extends SandPlay
## シャッターの効果(GameDesign.md 9章): 設置で、駒の頭上の砂の杯がまん中から割れ、
## 割れ目から白いひびがぎざぎざに砂の面を走って静止した相手の駒それぞれへ届き、駒が砕ける


func _init() -> void:
	hit = .38
	total = .60
	up = 90.0


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var ice := [Color.WHITE, UiPalette.CRYSTAL, colors[0]]
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var shard := actor(
			92.0, near(0, 40), {"shape": forms()[i], "source": from, "pivot": Vector2(0, 0.46)}
		)
		shard.form(0.10).at(0.12).turn(way * 0.5, 0.12, SandActor.OUT).at(0.26).crumble(
			0.24, Vector2(way * 50.0, 0), 90.0
		)
	puff(near(0, 70), 0.13, 40, Vector2(0, -40), {"hue": ice, "wild": Vector2(340, 260)})
	for i in targets.size():
		var crack := jagged(foot, base(i), 20.0, 6)
		line(crack, 0.13, 0.24, 0.22, 200, {"hue": ice, "area": Vector2(3, 2), "size": 3.8})
		trace(
			crack,
			0.13,
			0.24,
			90,
			Vector2(0, -130),
			{"hue": ice, "area": Vector2(5, 3), "wild": Vector2(120, 80), "life": 0.26}
		)
		puff(
			over(i, -10),
			0.38,
			60,
			Vector2(0, -120),
			{
				"hue": ice,
				"area": Vector2(30, 36),
				"wild": Vector2(420, 280),
				"size": 4.4,
				"life": 0.45,
				"floor": base(i).y + 5.0
			}
		)
