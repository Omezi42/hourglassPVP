extends SandPlay
## 砂王の呼び声(GameDesign.md 9章): 離した位置に砂の冠が現れて呼び声の輪が広がり、
## 空いたくぼみへ砂の柱が降りて、届いたところでモートが現れる(1体ごと)


func _init() -> void:
	hit = .46
	total = .76


func open() -> void:
	var crown := actor(110.0, near(0, 0))
	crown.form(0.16).grow(1.18, 0.06, SandActor.OUT).grow(1.0, 0.10).at(0.34).crumble(
		0.26, Vector2.ZERO, 50.0
	)
	ring(from, 150.0, 0.16)
	flow(
		from,
		over(0, 170),
		0.14,
		0.16,
		110,
		50.0,
		{"area": Vector2(30, 16), "spread": Vector2(12, 12)}
	)
	var pillar := whirl(320, base(0), 190.0, Vector2(26, 16), 3.0)
	(
		pillar
		. at(0.22)
		. form(0.16)
		. at(0.42)
		. size(Vector2(1.5, 0.3), 0.20, SandActor.OUT)
		. meanwhile()
		. crumble(0.24)
	)
	jet(
		over(0, 150),
		0.22,
		0.22,
		150,
		Vector2(0, 420),
		{"area": Vector2(14, 10), "wild": Vector2(30, 60), "floor": base(0).y + 4.0}
	)
