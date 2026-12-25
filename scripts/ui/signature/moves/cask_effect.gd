extends SandPlay
## キャスクの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の樽が転がり出て傾き、
## 口から砂が太い筋で駒の頭へ注がれて跳ね、明るい波紋が広がる


func _init() -> void:
	hit = .54
	total = .76
	up = 120.0


func open() -> void:
	var hang := near(0, 104)
	var barrel := actor(84.0, hang + Vector2(-70, 0) * zoom, {"source": from, "turn": -2.2})
	(
		barrel
		. form(0.12)
		. at(0.06)
		. fly(hang, 0.18, SandActor.OUT)
		. meanwhile()
		. turn(0.0, 0.18, SandActor.OUT)
		. turn(2.0, 0.12, SandActor.SOFT)
		. at(0.38)
		. shake(Vector2(1, 2), 5.0, 0.16)
		. at(0.56)
		. crumble(0.20, Vector2.ZERO, 80.0)
	)
	jet(
		hang + Vector2(26, 20) * zoom,
		0.30,
		0.24,
		240,
		Vector2(-70, 260),
		{
			"area": Vector2(9, 5),
			"wild": Vector2(26, 60),
			"floor": foot.y + 4.0,
			"size": 4.0,
			"life": 0.5
		}
	)
	puff(
		near(0, 20), 0.46, 50, Vector2(0, -170), {"area": Vector2(26, 5), "wild": Vector2(230, 100)}
	)
