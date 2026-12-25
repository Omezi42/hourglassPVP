extends SandPlay
## フリーズの登場(GameDesign.md 9章): 登場で、足元から霜の砂がひびのように器を這い上がり、
## 胸の前で雪の結晶が開いて半回転し、凍りついた霜ごと砂になって落ちる


func _init() -> void:
	hit = .30
	total = 1.10


func sound() -> int:
	return SoundBank.Sfx.SIG_FREEZE


func open() -> void:
	var pale := [Color.WHITE, UiPalette.CRYSTAL, colors[0]]
	for i in 5:
		var x := -52.0 + 26.0 * i
		line(
			jagged(near(x, 2), near(x * 0.55, 150 - absf(x) * 0.8), 9.0, 4),
			0.32 + 0.03 * i,
			0.24,
			0.24,
			70,
			{"hue": pale, "area": Vector2(3, 3), "size": 3.0}
		)
	ripple(from, 110.0, 0.30)
	var flake := actor(118.0, near(0, 82), {"source": near(0, 6), "hue": pale})
	(
		flake
		. grow(0.5, 0.0)
		. at(0.46)
		. form(0.18)
		. meanwhile()
		. grow(1.0, 0.18, SandActor.OVER)
		. at(0.50)
		. turn(PI / 3.0, 0.34)
	)
	flake.at(0.86).crumble(0.24, Vector2.ZERO, 90.0)
	trace(
		round_path(near(0, 82), Vector2(66, 66)),
		0.62,
		0.2,
		60,
		Vector2.ZERO,
		{"hue": [Color.WHITE], "wild": Vector2(30, 30), "fall": 0.1, "life": 0.24}
	)
