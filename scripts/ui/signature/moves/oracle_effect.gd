extends SandPlay
## オラクルの効果(GameDesign.md 9章): 砂術を使うたび、駒の頭上に砂の占い師の顔が浮かび、
## 目を伏せるように傾いて砂を放ち、相手の駒それぞれへ降りた砂が足元から1粒ずつ昇っていく


func _init() -> void:
	hit = .58
	total = .80
	up = 150.0


func open() -> void:
	var hang := near(0, 90)
	var face := actor(100.0, hang, {"source": from})
	(
		face
		. form(0.16)
		. at(0.16)
		. size(Vector2(1.04, 0.94), 0.12)
		. size(Vector2.ONE, 0.14)
		. at(0.48)
		. crumble(0.32, Vector2.ZERO, 70.0)
	)
	for i in targets.size():
		flow(
			hang,
			over(i, -40),
			0.18,
			0.28,
			90,
			50.0,
			{"area": Vector2(30, 20), "spread": Vector2(24, 10), "lag": 0.35, "size": 3.4}
		)
		var bead := actor(
			18.0, base(i), {"shape": SandForms.disc(), "hue": [Color.WHITE, colors[0], colors[1]]}
		)
		bead.at(0.42).form(0.05).at(0.44).fly(over(i, 56), 0.22, SandActor.OUT).crumble(
			0.10, Vector2.ZERO, -30.0
		)
		tail(bead, 0.44, 0.22, 40, {"area": Vector2(4, 4)})
