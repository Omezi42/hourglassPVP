extends SandPlay
## クロックタワーの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の時計塔がせり上がって鐘が揺れ、
## 音の輪が3つ、だんだん大きくなって相手の体力の溝へ届き、砂がはじける


func _init() -> void:
	hit = .77
	total = .99
	up = 170.0


func sound() -> int:
	return SoundBank.Sfx.SIG_CLOCKTOWER


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.05), motif("last_hour")]


func open() -> void:
	var way := side_of(0)
	var tower := actor(120.0, near(0, 52), {"source": from, "pivot": Vector2(0, 0.48)})
	(
		tower
		. size(Vector2(0.9, 0.1), 0.0)
		. form(0.12)
		. meanwhile()
		. size(Vector2.ONE, 0.20, SandActor.OUT)
		. at(0.26)
		. sway(0.05, 3.0, 0.44)
		. at(0.72)
		. crumble(0.27, Vector2.ZERO, 80.0)
	)
	var mouth := near(0, 128)
	var bell := actor(
		40.0,
		mouth + Vector2(0, -22) * zoom,
		{
			"shape": forms()[2],
			"source": from,
			"pivot": Vector2(0, -0.45),
			"hue": [Color.WHITE, colors[0], colors[1]]
		}
	)
	bell.at(0.12).form(0.12).at(0.22).sway(0.7 * way, 3.0, 0.48).at(0.72).crumble(0.2)
	for i in 3:
		var leave := 0.24 + 0.14 * i
		var wave := actor(70.0 + 26.0 * i, mouth, {"shape": forms()[1]})
		(
			wave
			. grow(0.35, 0.0)
			. at(leave)
			. form(0.05)
			. meanwhile()
			. fly(targets[0], 0.25, SandActor.EVEN)
			. meanwhile()
			. grow(1.0, 0.25)
			. at(leave + 0.24)
			. crumble(0.10, Vector2.ZERO, 0.0)
		)
