extends SandPlay
## クロックワークの登場(GameDesign.md 9章): 登場で、立ち上がると駒の頭上に大小三つの砂の歯車が現れて
## 噛み合って回り、最後に小さな歯車がカチリと弾んで止まり、砂粒が跳ねる


func _init() -> void:
	hit = .30
	total = 1.18
	up = 196.0


func sound() -> int:
	return SoundBank.Sfx.SIG_CLOCKWORK


func forms() -> Array:
	return [motif("wheel")]


func open() -> void:
	var spots := [Vector2(-34, 176), Vector2(36, 196), Vector2(80, 156)]
	var sides := [88.0, 64.0, 44.0]
	for i in 3:
		var way := 1.0 if i % 2 == 0 else -1.0
		var place: Vector2 = spots[i]
		var gear := actor(
			sides[i],
			near(place.x, place.y),
			{"shape": forms()[0], "source": near(place.x, place.y - 40.0)}
		)
		var turns: float = way * 3.4 * 88.0 / sides[i]
		gear.at(0.30 + 0.06 * i).form(0.16).at(0.32 + 0.06 * i).spin(
			turns, 0.52 - 0.06 * i, SandActor.SOFT
		)
		(
			gear
			. at(0.84)
			. turn(turns + way * 0.35, 0.05, SandActor.OUT)
			. turn(turns + way * 0.2, 0.06)
			. at(0.98)
			. crumble(0.18, Vector2.ZERO, 90.0)
		)
	puff(
		near(6, 188),
		0.86,
		34,
		Vector2(0, -60),
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(280, 220), "size": 3.0, "life": 0.3}
	)
	puff(
		near(58, 176),
		0.86,
		24,
		Vector2(0, -60),
		{"hue": [Color.WHITE, colors[0]], "wild": Vector2(240, 200), "size": 3.0, "life": 0.3}
	)
