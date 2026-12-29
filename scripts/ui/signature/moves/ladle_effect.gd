extends SandPlay
## ラドルの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の鉢と匙が現れて左右へ振られ、
## 左の駒から順にひと掬いずつ砂を山なりに投げ、届いた駒から明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64
	up = 120.0


func open() -> void:
	arrive_in_turn(0.28)
	var hang := near(0, 86)
	var bowl := actor(100.0, hang, {"source": from})
	bowl.form(0.12).at(0.08).sway(0.34, 2.0, 0.34).at(0.44).crumble(0.20, Vector2.ZERO, 80.0)
	for i in targets.size():
		flow(
			hang + Vector2(0, -20) * zoom,
			over(i, 34),
			arrival(i) - 0.20,
			0.20,
			90,
			70.0,
			{"area": Vector2(12, 6), "spread": Vector2(16, 6), "lag": 0.3, "size": 4.0}
		)
		puff(
			over(i, 30),
			arrival(i),
			26,
			Vector2(0, -150),
			{"wild": Vector2(200, 90), "floor": base(i).y}
		)
