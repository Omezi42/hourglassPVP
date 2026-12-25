extends SandPlay
## パラレル(GameDesign.md 9章): 離した位置から砂の筋が空いたくぼみそれぞれへ分かれて流れ、
## くぼみの上に寝た砂の万華鏡の模様が回りながら広がり、中から砂が立ちのぼって写しが現れる


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	for i in targets.size():
		flow(
			from,
			base(i),
			0.02,
			0.32,
			130,
			60.0,
			{"area": Vector2(20, 20), "spread": Vector2(20, 8), "lag": 0.35, "size": 3.8}
		)
		var rose := actor(150.0, base(i), {"source": base(i), "flat": 0.36, "alpha": 0.85})
		(
			rose
			. grow(0.3, 0.0)
			. at(0.18)
			. form(0.10)
			. meanwhile()
			. grow(1.0, 0.26, SandActor.OUT)
			. at(0.18)
			. spin(2.4, 0.50, SandActor.SOFT)
			. at(0.56)
			. crumble(0.18, Vector2.ZERO, -40.0)
		)
		jet(
			base(i),
			0.40,
			0.18,
			110,
			Vector2(0, -300),
			{
				"area": Vector2(40, 5),
				"wild": Vector2(40, 90),
				"fall": 0.3,
				"size": 3.8,
				"life": 0.36
			}
		)
