extends SandPlay
## レイジの効果(GameDesign.md 9章): 落砂で、駒の頭上に赤く灼けた砂の雄牛が現れて頭を低く構え、
## 角を振り上げて鼻から砂を噴き、熱が駒の縁をひと回りなぞって明るい波紋が広がる


func _init() -> void:
	hit = .54
	total = .84
	up = 146.0


func open() -> void:
	var hang := near(0, 92)
	var bull := actor(100.0, hang, {"source": from, "hue": fire(), "pivot": Vector2(-0.2, 0.3)})
	(
		bull
		. at(0.0)
		. by(Vector2(-20, 30), 0.0)
		. form(0.14)
		. at(0.12)
		. turn(0.35, 0.12, SandActor.OUT)
		. shake(Vector2(3, 0), 4.0, 0.12)
		. at(0.36)
		. turn(-0.30, 0.08, SandActor.IN)
		. turn(0.0, 0.14, SandActor.OVER)
	)
	bull.at(0.56).crumble(0.28, Vector2.ZERO, 80.0)
	jet(
		hang + Vector2(40, 20) * zoom,
		0.24,
		0.12,
		50,
		Vector2(200, 90),
		{"hue": hues(UiPalette.SMOKE), "area": Vector2(4, 4), "wild": Vector2(60, 40), "life": 0.3}
	)
	trace(
		round_path(from, Vector2(62, 82), PI * 0.5, 1.0),
		0.30,
		0.26,
		190,
		Vector2(0, -50),
		{"hue": fire(), "area": Vector2(4, 4), "wild": Vector2(30, 40), "fall": -0.1, "life": 0.3}
	)
