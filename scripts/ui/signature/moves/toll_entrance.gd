extends SandPlay
## トールの登場(GameDesign.md 9章): 登場で、立ち上がった駒の前へ砂の遮断の柵が上から落ちて弾み、
## 投げ込まれた金貨が回りながら柵の裏へ落ちて砂粒が跳ねる


func _init() -> void:
	hit = .30
	total = 1.08
	up = 100.0


func sound() -> int:
	return SoundBank.Sfx.SIG_TOLL


func forms() -> Array:
	return [SandShape.of(card), SandForms.coin()]


func open() -> void:
	var gate := actor(
		128.0, from + Vector2(0, -70) * zoom, {"source": near(0, 100), "pivot": Vector2(0, 0.42)}
	)
	(
		gate
		. at(0.30)
		. form(0.12)
		. at(0.42)
		. fly(from + Vector2(0, 10) * zoom, 0.12, SandActor.IN)
		. size(Vector2(1.06, 0.88), 0.04)
		. size(Vector2.ONE, 0.09, SandActor.OVER)
		. at(0.88)
		. crumble(0.18, Vector2.ZERO, 60.0)
	)
	puff(
		from,
		0.54,
		60,
		Vector2(0, -110),
		{
			"hue": dust(from),
			"area": Vector2(56, 4),
			"wild": Vector2(260, 80),
			"floor": from.y + 12.0,
			"size": 4.0
		}
	)
	var coin := actor(32.0, near(-120, 60), {"shape": forms()[1], "hue": hues(UiPalette.GOLD)})
	(
		coin
		. at(0.52)
		. form(0.05)
		. at(0.56)
		. fly(near(4, 70), 0.28, SandActor.EVEN, 110.0)
		. meanwhile()
		. flap(4, 0.28, 0.12)
		. crumble(0.08)
	)
	tail(coin, 0.56, 0.28, 60, {"hue": hues(UiPalette.GOLD), "area": Vector2(6, 6)})
	puff(
		near(4, 74),
		0.84,
		34,
		Vector2(0, -150),
		{"hue": hues(UiPalette.GOLD), "wild": Vector2(200, 110)}
	)
