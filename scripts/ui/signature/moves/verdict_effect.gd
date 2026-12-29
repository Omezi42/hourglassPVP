extends SandPlay
## 時の裁き(GameDesign.md 9章): 対象の頭上に砂の木槌が現れて振りかぶり、ひと息おいて打ち下ろされ、
## 足元の砂が左右へ跳ねて対象が砕ける


func _init() -> void:
	hit = .64
	total = .86


func forms() -> Array:
	return [
		SandForms.part(
			card, "head", func(at: Vector2) -> bool: return not (at.x < 0.0 and at.y > 0.15)
		)
	]


func open() -> void:
	var way := side_of(0)
	var grip := over(0, -16, 92.0)
	var gavel := actor(
		150.0,
		grip,
		{"shape": forms()[0], "source": from, "pivot": Vector2(0.46, 0.13), "turn": 0.4}
	)
	(
		gavel
		. form(0.26)
		. at(0.22)
		. turn(0.8, 0.20, SandActor.OUT)
		. at(0.54)
		. turn(-0.55, 0.10, SandActor.IN)
		. turn(-0.42, 0.08)
		. at(0.68)
		. crumble(0.18, Vector2(20.0, 0), 80.0)
	)
	flow(from, grip, 0.0, 0.22, 110, 30.0, {"spread": Vector2(60, 40)})
	for side: float in [-1.0, 1.0]:
		puff(
			base(0, side * 24.0),
			0.64,
			46,
			Vector2(side * 320.0, -170),
			{"hue": dust(base(0)), "wild": Vector2(220, 130), "floor": base(0).y + 5.0, "size": 4.0}
		)
