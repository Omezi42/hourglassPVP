extends SandPlay
## エンバーの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の火鉢が現れて炎が揺れ、
## 赤い燠が1つ弾き出されて火の粉の尾を引きながら対象へ落ち、当たった所で炎が噴き上がる


func _init() -> void:
	hit = .60
	total = .82
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var hang := near(0, 88)
	var pot := actor(104.0, hang, {"source": from})
	(
		pot
		. form(0.16)
		. at(0.24)
		. size(Vector2(1.1, 0.88), 0.06)
		. size(Vector2(0.96, 1.08), 0.06)
		. size(Vector2.ONE, 0.06)
		. at(0.52)
		. crumble(0.30, Vector2.ZERO, 80.0)
	)
	jet(
		hang + Vector2(0, -20) * zoom,
		0.10,
		0.34,
		70,
		Vector2(0, -150),
		{"hue": fire(), "area": Vector2(12, 6), "wild": Vector2(70, 60), "fall": 0.0, "life": 0.32}
	)
	var coal := actor(26.0, hang + Vector2(0, -14) * zoom, {"shape": forms()[1], "hue": fire()})
	coal.at(0.20).form(0.06).at(0.30).fly(over(0, 6), 0.30, SandActor.EVEN, 56.0).crumble(0.06)
	tail(coal, 0.30, 0.30, 150, {"hue": fire(), "area": Vector2(6, 6), "size": 3.4, "life": 0.4})
	jet(
		over(0, -30),
		0.60,
		0.14,
		120,
		Vector2(0, -280),
		{
			"hue": fire(),
			"area": Vector2(24, 8),
			"wild": Vector2(120, 100),
			"fall": 0.0,
			"size": 4.0,
			"life": 0.36
		}
	)
