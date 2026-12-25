extends SandPlay
## スカウトの登場(GameDesign.md 9章): 登場で、立ち上がった駒の脇に砂の望遠鏡が立って筒を振り上げ、
## 相手の山札へ光の筋が伸びて、山札の上に札が1枚浮かんで光る


func _init() -> void:
	hit = .30
	total = .96
	up = 100.0


func sound() -> int:
	return SoundBank.Sfx.SIG_SCOUT


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var spot := deck(foe()) + Vector2(0, 34 * ahead() * -1.0) * zoom
	var way := 1.0 if spot.x >= from.x else -1.0
	var tube := actor(
		104.0,
		near(way * 70.0, 6),
		{"source": near(way * 60.0, 0), "flip": way > 0.0, "pivot": Vector2(0, 0.46)}
	)
	(
		tube
		. at(0.28)
		. form(0.14)
		. at(0.42)
		. turn(-way * 0.2, 0.08)
		. turn(way * 0.10, 0.10, SandActor.OVER)
		. at(0.78)
		. crumble(0.18, Vector2.ZERO, 70.0)
	)
	var lens := near(way * 116.0, 92)
	puff(
		lens,
		0.56,
		24,
		Vector2.ZERO,
		{"hue": [Color.WHITE], "wild": Vector2(200, 160), "life": 0.2, "fall": 0.0}
	)
	line(span(lens, spot, -20.0), 0.56, 0.14, 0.18, 170, {"area": Vector2(2, 2), "size": 3.0})
	var slip := actor(60.0, spot, {"shape": forms()[1], "source": deck(foe())})
	slip.at(0.64).form(0.12).at(0.80).crumble(0.16, Vector2.ZERO, 30.0)
