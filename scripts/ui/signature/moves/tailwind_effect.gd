extends SandPlay
## 追い風(GameDesign.md 9章): 離した位置から砂まじりの風の筋が3本うねりながら対象へ吹き寄せ、
## 駒を抜けて足元から相手の側へ走り去り、明るい波紋が広がる


func _init() -> void:
	hit = .40
	total = .81


func open() -> void:
	var forth := ahead()
	var gust := actor(104.0, from, {"source": from, "flip": targets[0].x < from.x})
	gust.form(0.12).at(0.10).fly(over(0, 0), 0.30, SandActor.IN).crumble(
		0.18, Vector2(0, forth * 90.0), 0.0
	)
	for i in 3:
		var bend := Vector2(0, -44 + 44 * i) * zoom
		var goal := over(0, 0) + bend
		var wavy := func(k: float) -> Vector2:
			return (from + bend).lerp(goal, k) + Vector2(0, sin(k * TAU + i) * 16.0 * zoom)
		trace(
			wavy,
			0.04 + 0.03 * i,
			0.32,
			130,
			Vector2.ZERO,
			{
				"hue": hues(UiPalette.WIND),
				"area": Vector2(5, 3),
				"wild": Vector2(30, 16),
				"fall": 0.0,
				"life": 0.3
			}
		)
		var start := base(0, -34.0 + 34.0 * i)
		trace(
			span(start, start + Vector2(0, forth * 120.0) * zoom),
			0.40,
			0.18,
			90,
			Vector2(0, forth * 60.0),
			{"area": Vector2(4, 4), "wild": Vector2(26, 30), "fall": 0.0, "life": 0.3, "size": 3.6}
		)
