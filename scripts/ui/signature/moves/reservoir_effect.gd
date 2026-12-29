extends SandPlay
## リザーバーの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の水甕が現れて縁まで満ち、
## 傾いた口から砂の水が弧を描いて味方の駒へ注がれ、しぶきが跳ねて明るい波紋が広がる


func _init() -> void:
	hit = .44
	total = .66
	up = 130.0


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 92)
	var jar := actor(96.0, hang, {"source": from})
	(
		jar
		. form(0.12)
		. at(0.10)
		. size(Vector2(1.06, 0.95), 0.05)
		. size(Vector2.ONE, 0.05)
		. turn(way * 0.75, 0.12, SandActor.OUT)
		. at(0.44)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	flow(
		hang + Vector2(way * 40.0, -26) * zoom,
		over(0, 36),
		0.18,
		0.30,
		280,
		50.0,
		{"hue": water(), "area": Vector2(10, 5), "spread": Vector2(16, 5), "lag": 0.5, "size": 4.0}
	)
	jet(
		over(0, 36),
		0.36,
		0.12,
		90,
		Vector2(0, -120),
		{
			"hue": water(),
			"area": Vector2(20, 5),
			"wild": Vector2(220, 90),
			"floor": base(0).y + 4.0,
			"size": 3.4
		}
	)
