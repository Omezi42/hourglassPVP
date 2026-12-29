extends SandPlay
## ウォールの登場(GameDesign.md 9章): 登場で、通常より高くから重く落ちて砂丘が揺れ、
## 足元から石畳のひびが四方へ走って、砂の石垣が低くせり上がってから崩れる


func _init() -> void:
	hit = .30
	total = 1.06


func sound() -> int:
	return SoundBank.Sfx.SIG_WALL


func heavy_land() -> bool:
	return true


func forms() -> Array:
	return [SandForms.part(card, "low", func(at: Vector2) -> bool: return at.y > -0.06)]


func open() -> void:
	var stones := actor(
		170.0, near(0, 8), {"shape": forms()[0], "pivot": Vector2(0, 0.5), "source": near(0, -10)}
	)
	stones.size(Vector2(1.0, 0.06), 0.0).at(0.30).form(0.06).meanwhile().size(
		Vector2.ONE, 0.16, SandActor.OVER
	)
	stones.at(0.72).crumble(0.32, Vector2.ZERO, 60.0)
	for i in 7:
		var way := Vector2.from_angle(PI * (0.06 + 0.88 * i / 6.0)) * Vector2(190, 46) * zoom
		var from_edge := from + way * 0.18
		line(
			jagged(from_edge, from + way, 9.0, 4),
			0.30,
			0.14,
			0.52,
			46,
			{"hue": [(colors[2] as Color).darkened(0.45)], "size": 3.0}
		)
		puff(
			from + way,
			0.42,
			8,
			Vector2(0, -150),
			{"hue": dust(from), "floor": from.y + way.y / zoom + 4.0, "size": 4.2, "life": 0.5}
		)
	ripple(from, 176.0, 0.30)
