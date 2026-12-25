extends SandPlay
## コロッサスの登場(GameDesign.md 9章): 登場で高くから重く落ちて砂丘が揺れ、足元から地響きの輪が二重
## に広がって、砂の柱が左右へ順に噴き上がる


func _init() -> void:
	hit = .36
	total = 1.08


func sound() -> int:
	return SoundBank.Sfx.SIG_COLOSSUS


func heavy_land() -> bool:
	return true


func open() -> void:
	for i in 3:
		ripple(from, 150.0 + 80.0 * i, 0.36 + 0.10 * i)
	puff(
		from,
		0.36,
		160,
		Vector2(0, -260),
		{
			"hue": dust(from),
			"area": Vector2(56, 4),
			"wild": Vector2(720, 200),
			"floor": from.y + 6.0,
			"size": 4.6,
			"life": 0.6
		}
	)
	for i in 3:
		for way: float in [-1.0, 1.0]:
			var spot := near(way * (84.0 + 62.0 * i), 0)
			var spout := {
				"hue": dust(from) + colors,
				"area": Vector2(12, 3),
				"wild": Vector2(70, 120),
				"floor": from.y + 6.0,
				"size": 4.2,
				"life": 0.5
			}
			jet(spot, 0.44 + 0.10 * i, 0.12, 80 - 16 * i, Vector2(0, -330 + 60 * i), spout)
	var helm := actor(120.0, near(0, 88), {"source": near(0, 60), "alpha": 0.9})
	(
		helm
		. grow(0.8, 0.0)
		. at(0.62)
		. form(0.12)
		. meanwhile()
		. grow(1.0, 0.14, SandActor.OVER)
		. at(0.84)
		. crumble(0.22, Vector2.ZERO, 90.0)
	)
