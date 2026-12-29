extends SandPlay
## 溢れ砂(GameDesign.md 9章): 離した位置から砂の波頭が盛り上がり、うねりながら対象の駒へ押し寄せて打
## ち当たり、しぶきが砕ける(1点ごとに繰り返す)


func _init() -> void:
	hit = .36
	total = .58


func open() -> void:
	var blue := water()
	var way := side_of(0)
	var wave := actor(
		96.0,
		from + Vector2(0, 30) * zoom,
		{
			"source": from + Vector2(0, 40) * zoom,
			"hue": blue,
			"flip": way < 0.0,
			"pivot": Vector2(0, 0.4)
		}
	)
	wave.size(Vector2(1.1, 0.3), 0.0).form(0.10).meanwhile().size(
		Vector2(1.0, 1.1), 0.16, SandActor.OUT
	)
	(
		wave
		. at(0.14)
		. fly(base(0, -way * 24.0), 0.22, SandActor.IN, 24.0)
		. size(Vector2(1.4, 0.5), 0.05)
		. crumble(0.12, Vector2(way * 80.0, 0), 40.0)
	)
	tail(
		wave,
		0.10,
		0.26,
		190,
		{"hue": blue, "area": Vector2(36, 8), "wild": Vector2(80, 60), "fall": 0.5, "size": 3.8}
	)
	puff(
		over(0, -10),
		0.36,
		110,
		Vector2(way * 120.0, -330),
		{
			"hue": blue,
			"area": Vector2(26, 16),
			"wild": Vector2(280, 180),
			"floor": base(0).y + 5.0,
			"size": 4.0,
			"life": 0.5
		}
	)
