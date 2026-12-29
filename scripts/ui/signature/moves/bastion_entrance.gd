extends SandPlay
## バスティオンの登場(GameDesign.md 9章): 登場で高くから重く落ちて砂丘が揺れ、駒の左右から砂の城壁が
## せり上がって前でかみ合い、胸壁に燠の光が走ってから崩れる


func _init() -> void:
	hit = .36
	total = 1.10


func sound() -> int:
	return SoundBank.Sfx.SIG_BASTION


func heavy_land() -> bool:
	return true


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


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
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var wall := actor(
			214.0,
			near(way * 46.0, 0),
			{"shape": forms()[i], "source": near(way * 46.0, 0), "pivot": Vector2(0, 0.24)}
		)
		(
			wall
			. size(Vector2(1.0, 0.1), 0.0)
			. at(0.46)
			. form(0.12)
			. meanwhile()
			. size(Vector2.ONE, 0.18, SandActor.OUT)
			. at(0.64)
			. fly(near(0, 0), 0.10, SandActor.IN)
			. shake(Vector2(3, 0), 2.0, 0.08)
		)
		wall.at(0.90).crumble(0.20, Vector2.ZERO, 80.0)
		trace(
			span(near(0, 84), near(way * 98.0, 84)),
			0.76,
			0.12,
			50,
			Vector2(0, -50),
			{"hue": fire(), "area": Vector2(4, 4), "life": 0.28}
		)
	puff(
		near(0, 40), 0.74, 40, Vector2(0, -60), {"area": Vector2(4, 40), "wild": Vector2(200, 100)}
	)
