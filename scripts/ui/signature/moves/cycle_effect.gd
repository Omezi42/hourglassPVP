extends SandPlay
## サイクルの効果(GameDesign.md 9章): 反転で、返った駒の足元に砂の矢印の輪が寝て現れて一回転し、
## 輪から離れた砂の弧が味方の駒へ左から順に跳んで、明るい波紋が広がる


func _init() -> void:
	hit = .52
	total = .82


func open() -> void:
	arrive_in_turn(0.38)
	var plate := actor(160.0, foot, {"source": from, "flat": 0.34})
	(
		plate
		. form(0.14)
		. at(0.06)
		. spin(TAU, 0.44, SandActor.SOFT)
		. meanwhile()
		. grow(1.15, 0.44)
		. at(0.54)
		. crumble(0.26, Vector2.ZERO, 0.0)
	)
	trace(
		round_path(foot, Vector2(80, 27), 0.0, 1.0),
		0.08,
		0.36,
		120,
		Vector2(0, -70),
		{"wild": Vector2(40, 40), "life": 0.3, "fall": 0.3}
	)
	for i in targets.size():
		var leave := 0.18
		flow(
			foot + Vector2(side_of(i) * 60.0, 0) * zoom,
			over(i, 10),
			leave,
			arrival(i) - leave,
			90,
			86.0,
			{"area": Vector2(8, 4), "size": 3.6, "lag": 0.3}
		)
