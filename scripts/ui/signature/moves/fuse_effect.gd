extends SandPlay
## フューズの効果(GameDesign.md 9章): 余砂で、対象に砂の爆薬筒が括りつけられ、小山から伸びた導火線を
## 火の点が這って届いた瞬間に、筒が爆ぜて砂がはじける


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var start := foot + Vector2(0, -8) * zoom
	var goal := over(0, -6)
	var stick := actor(74.0, goal, {"source": goal})
	(
		stick
		. at(0.04)
		. form(0.14)
		. at(0.40)
		. shake(Vector2(2, 2), 6.0, 0.14)
		. at(0.54)
		. grow(1.6, 0.05, SandActor.OUT)
		. meanwhile()
		. crumble(0.12, Vector2.ZERO, 0.0)
	)
	var tie := goal + Vector2(30, 22) * zoom
	var rope := func(k: float) -> Vector2:
		return start.lerp(tie, k) + Vector2(sin(k * TAU * 2.0) * 16.0, 0) * zoom
	line(
		rope,
		0.0,
		0.18,
		0.12,
		170,
		{"hue": hues(UiPalette.FUSE_HEMP), "area": Vector2(2, 2), "size": 3.0}
	)
	trace(
		rope,
		0.20,
		0.34,
		190,
		Vector2(0, -30),
		{
			"hue": [Color.WHITE, UiPalette.FUSE_SPARK, UiPalette.EMBER],
			"area": Vector2(3, 3),
			"wild": Vector2(110, 110),
			"size": 3.2,
			"life": 0.22
		}
	)
	puff(
		goal,
		0.54,
		90,
		Vector2(0, -60),
		{"hue": fire(), "wild": Vector2(760, 560), "size": 4.2, "life": 0.45}
	)
