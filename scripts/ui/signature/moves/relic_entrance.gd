extends SandPlay
## レリックの登場(GameDesign.md 9章): 登場で、足元の砂から古い砂の壺が掘り出されて傾き、
## 口から明るい砂粒がこぼれて1つの札になり、手札へ飛んでいく


func _init() -> void:
	hit = .30
	total = 1.10


func sound() -> int:
	return SoundBank.Sfx.SIG_RELIC


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var way := -1.0
	var seat := near(way * 74.0, 40)
	var jar := actor(84.0, near(way * 74.0, -10), {"source": near(way * 74.0, -6)})
	(
		jar
		. at(0.30)
		. form(0.14)
		. meanwhile()
		. fly(seat, 0.20, SandActor.OUT)
		. at(0.52)
		. turn(way * 1.2, 0.16, SandActor.OVER)
		. at(0.86)
		. crumble(0.22, Vector2.ZERO, 50.0)
	)
	puff(
		near(way * 74.0, 0),
		0.32,
		60,
		Vector2(0, -180),
		{
			"hue": dust(from),
			"area": Vector2(26, 4),
			"wild": Vector2(200, 120),
			"floor": from.y + 5.0
		}
	)
	var mouth := seat + Vector2(way * 40.0, -14) * zoom
	jet(
		mouth,
		0.60,
		0.18,
		70,
		Vector2(way * 60.0, 30),
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(50, 40), "floor": from.y + 5.0}
	)
	var slip := deal(mouth, 0.72, 0.32, hand())
