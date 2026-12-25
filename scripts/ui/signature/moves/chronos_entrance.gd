extends SandPlay
## クロノスの登場(GameDesign.md 9章): 登場で高くから重く落ちて砂丘が揺れ、駒の足元に寝た文字盤が砂か
## ら浮かび、一回りして噛み合って止まる(反転できない印)


func _init() -> void:
	hit = .36
	total = 1.18


func sound() -> int:
	return SoundBank.Sfx.SIG_CHRONOS


func heavy_land() -> bool:
	return true


func open() -> void:
	puff(
		from,
		0.36,
		110,
		Vector2(0, -210),
		{
			"hue": dust(from),
			"area": Vector2(46, 4),
			"wild": Vector2(620, 160),
			"floor": from.y + 6.0,
			"size": 4.2,
			"life": 0.55
		}
	)
	ripple(from, 180.0, 0.36)
	var dial := actor(236.0, from, {"flat": 0.34, "alpha": 0.72})
	(
		dial
		. at(0.40)
		. form(0.20)
		. at(0.44)
		. spin(TAU, 0.44, SandActor.OUT)
		. shake(Vector2(5, 0), 2.0, 0.10)
		. at(1.0)
		. crumble(0.18, Vector2.ZERO, 0.0)
	)
	trace(
		round_path(from, Vector2(118, 40), 0.0, 1.0),
		0.46,
		0.40,
		150,
		Vector2(0, -90),
		{"wild": Vector2(50, 40), "life": 0.3, "fall": 0.4}
	)
	ripple(from, 130.0, 0.88)
	puff(
		from,
		0.88,
		50,
		Vector2(0, -150),
		{"area": Vector2(110, 6), "wild": Vector2(90, 80), "floor": from.y + 6.0}
	)
