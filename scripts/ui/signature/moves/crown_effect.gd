extends SandPlay
## クラウンの効果(GameDesign.md 9章): 設置で、駒から砂の王冠が浮かび上がって対象の頭上へ山なりに舞い
## 、頭に載って小さく弾んだところで明るい波紋が広がる


func _init() -> void:
	hit = .58
	total = .90
	up = 150.0


func open() -> void:
	var head := over(0, 66)
	var crown := actor(78.0, near(0, 30), {"source": from})
	crown.form(0.18).meanwhile().by(Vector2(0, 74), 0.0).at(0.0).fly(
		near(0, 104), 0.22, SandActor.OUT
	)
	crown.at(0.24).fly(head + Vector2(0, -24) * zoom, 0.24, SandActor.SOFT, 18.0).meanwhile().sway(
		0.28, 1.0, 0.24
	)
	crown.at(0.48).fly(head, 0.10, SandActor.IN).size(Vector2(1.14, 0.8), 0.05).size(
		Vector2.ONE, 0.09, SandActor.OVER
	)
	crown.at(0.70).crumble(0.20, Vector2.ZERO, 120.0)
	tail(crown, 0.24, 0.24, 70)
	for x: float in [-26.0, 0.0, 26.0]:
		puff(
			head + Vector2(x, -30) * zoom,
			0.60,
			12,
			Vector2(x * 2.0, -130),
			{"size": 3.4, "life": 0.35}
		)
