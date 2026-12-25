extends SandPlay
## ワッチャーの登場(GameDesign.md 9章): 登場で、駒の頭上に砂のフクロウが止まり、
## 左右を一度ずつ見渡してから、羽ばたくように砂へほどける(見張り役の印)


func _init() -> void:
	hit = .30
	total = 1.10


func sound() -> int:
	return SoundBank.Sfx.SIG_WATCHER


func open() -> void:
	var perch := near(0, 176)
	var owl := actor(88.0, perch, {"source": near(0, 90)})
	owl.at(0.06).form(0.24).size(Vector2(0.86, 1.06), 0.06).size(Vector2.ONE, 0.08, SandActor.OVER)
	owl.at(0.50).size(Vector2(-1, 1), 0.10).at(0.72).size(Vector2.ONE, 0.10)
	owl.at(0.88).by(Vector2(0, -26), 0.22, SandActor.IN).meanwhile().crumble(
		0.22, Vector2(0, -20), 0.0
	)
	for i in 2:
		var way := 1.0 if i == 0 else -1.0
		var gaze := span(near(way * 26.0, 184), near(way * 150.0, 150))
		trace(
			gaze,
			0.56 + 0.22 * i,
			0.14,
			60,
			Vector2.ZERO,
			{"area": Vector2(4, 9), "life": 0.24, "fall": 0.05, "wild": Vector2(16, 16)}
		)
	ripple(from, 108.0, 0.30)
