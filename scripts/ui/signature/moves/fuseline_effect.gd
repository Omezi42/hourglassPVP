extends SandPlay
## 導火線(GameDesign.md 9章): 離した位置の砂の爆弾から導火線が波打って繰り出され、
## 対象の足元をひと巻きして、結んだ端に火の点が灯って明るい波紋が広がる


func _init() -> void:
	hit = .50
	total = .72


func open() -> void:
	var hemp := {"hue": hues(UiPalette.FUSE_HEMP), "area": Vector2(2, 2), "size": 3.2}
	var bomb := actor(96.0, from)
	bomb.form(0.14).at(0.12).sway(0.12, 2.0, 0.26).at(0.42).crumble(0.26, Vector2.ZERO, 60.0)
	var tie := base(0, -46.0)
	var rope := func(k: float) -> Vector2:
		return from.lerp(tie, k) + Vector2(sin(k * TAU * 2.0) * 18.0, 0) * zoom
	line(rope, 0.08, 0.20, 0.16, 170, hemp)
	line(round_path(base(0), Vector2(50, 17), PI, 1.0), 0.28, 0.16, 0.16, 130, hemp)
	jet(
		tie,
		0.46,
		0.18,
		70,
		Vector2(0, -90),
		{
			"hue": [Color.WHITE, UiPalette.FUSE_SPARK, UiPalette.EMBER],
			"area": Vector2(3, 3),
			"wild": Vector2(130, 90),
			"size": 3.0,
			"life": 0.24
		}
	)
