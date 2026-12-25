extends SandPlay
## スルースの登場(GameDesign.md 9章): 登場で、立ち上がると駒の頭上に砂の水道橋がせり上がり、
## 上を水が左から右へ走って縁まで溜まり、最後に一滴だけ駒へこぼれる(持ち越したマナを溜める印)


func _init() -> void:
	hit = .30
	total = 1.18


func sound() -> int:
	return SoundBank.Sfx.SIG_SLUICE


func forms() -> Array:
	return [SandShape.of(card), motif("drip", SandShape.COARSE)]


func open() -> void:
	var blue := water()
	var bridge := actor(100.0, near(0, 112), {"source": near(0, 70), "pivot": Vector2(0, 0.48)})
	(
		bridge
		. size(Vector2(1.0, 0.3), 0.0)
		. at(0.30)
		. form(0.16)
		. meanwhile()
		. size(Vector2.ONE, 0.22, SandActor.OUT)
		. at(0.94)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	var left := near(-48, 208)
	var right := near(48, 208)
	trace(
		span(left, right),
		0.50,
		0.20,
		160,
		Vector2(30, -20),
		{
			"hue": blue,
			"area": Vector2(5, 5),
			"wild": Vector2(50, 40),
			"size": 3.6,
			"life": 0.28,
			"fall": 0.2
		}
	)
	for i in 3:
		var sag := Vector2(0, -5.0 * i) * zoom
		line(
			span(left + sag, right + sag, 4.0 - 4.0 * i),
			0.58 + 0.06 * i,
			0.12,
			0.30 - 0.05 * i,
			150,
			{"hue": blue, "area": Vector2(2, 2), "size": 3.4}
		)
	var drop := actor(26.0, right + Vector2(4, 10) * zoom, {"shape": forms()[1], "hue": blue})
	(
		drop
		. at(0.74)
		. form(0.10)
		. at(0.86)
		. fly(near(52, 14), 0.16, SandActor.IN)
		. size(Vector2(1.7, 0.4), 0.03)
		. crumble(0.10, Vector2.ZERO, 80.0)
	)
	puff(
		near(52, 6),
		1.02,
		26,
		Vector2(0, -130),
		{"hue": blue, "wild": Vector2(160, 70), "floor": from.y + 5.0, "life": 0.3}
	)
