extends SandPlay
## ミラーの登場(GameDesign.md 9章): 登場で、駒の前に砂の手鏡が立って照りがよぎり、
## 左から飛んできた砂の筋を斜め上へ跳ね返してから崩れる(硝子の印)


func _init() -> void:
	hit = .30
	total = 1.12


func sound() -> int:
	return SoundBank.Sfx.SIG_MIRROR


func open() -> void:
	var glass := actor(150.0, near(0, 78), {"source": near(0, 0)})
	glass.at(0.04).form(0.24).at(0.56).shake(Vector2(5, 0), 2.0, 0.18).at(0.80).crumble(
		0.30, Vector2(0, 0), 80.0
	)
	var face := near(-6, 102)
	trace(
		span(near(-32, 78), near(22, 128)),
		0.32,
		0.16,
		90,
		Vector2.ZERO,
		{"hue": [Color.WHITE], "area": Vector2(3, 14), "life": 0.15, "fall": 0.0}
	)
	flow(near(-230, 60), face, 0.36, 0.20, 90, 0.0, {"spread": Vector2(5, 7), "size": 3.4})
	flow(
		face,
		near(-170, 220),
		0.56,
		0.24,
		90,
		0.0,
		{"area": Vector2(5, 7), "spread": Vector2(12, 10), "size": 3.4}
	)
	puff(face, 0.56, 50, Vector2(-160, -120), {"wild": Vector2(300, 240), "size": 3.6})
	ripple(from, 112.0, 0.30)
