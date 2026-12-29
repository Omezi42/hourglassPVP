extends SandPlay
## 揺さぶりの一手(GameDesign.md 9章): 対象の鼻先に砂の口が現れて舌を出し、からかうように左右へ3度、
## だんだん大きく揺れて、最後の揺れで対象が返る


func _init() -> void:
	hit = .51
	total = .73


func open() -> void:
	var spot := over(0, 30)
	var face := actor(112.0, spot, {"source": from, "pivot": Vector2(0, -0.3)})
	face.at(0.0).by(Vector2(0, -34), 0.0).size(Vector2(1.0, 0.5), 0.0).form(0.18).at(0.08).size(
		Vector2.ONE, 0.12, SandActor.OVER
	)
	(
		face
		. at(0.18)
		. turn(-0.18, 0.06)
		. turn(0.30, 0.09)
		. turn(-0.42, 0.09)
		. turn(0.55, 0.08)
		. at(0.52)
		. crumble(0.18, Vector2(30, 0), 50.0)
	)
	flow(from, spot, 0.0, 0.18, 100, 30.0, {"spread": Vector2(40, 30)})
	for i in 3:
		var way := 1.0 if i % 2 == 0 else -1.0
		puff(
			over(0, 0, way * 46.0),
			0.26 + 0.09 * i,
			20 + 10 * i,
			Vector2(way * (150.0 + 60.0 * i), -50),
			{"area": Vector2(5, 26), "life": 0.3}
		)
