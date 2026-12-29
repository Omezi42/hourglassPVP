extends SandPlay
## 未来視(GameDesign.md 9章): 離した位置に月の札が伏せて現れ、くるりと表へ返って、
## 場に出るなら空いたくぼみへ、手札に加えるなら自分の手札へ、砂の尾を引いて飛ぶ


func _init() -> void:
	hit = .68
	total = .90


func forms() -> Array:
	return [SandForms.slip(), SandShape.of(card)]


func open() -> void:
	var back := actor(112.0, from, {"shape": forms()[0]})
	back.form(0.14).at(0.18).size(Vector2(0.04, 1.06), 0.10, SandActor.IN).crumble(
		0.02, Vector2.ZERO, 0.0
	)
	var face := actor(116.0, from, {"source": from})
	face.size(Vector2(0.04, 1.06), 0.0).at(0.27).form(0.02).at(0.28).size(
		Vector2.ONE, 0.12, SandActor.OVER
	)
	puff(
		from,
		0.28,
		50,
		Vector2(0, -30),
		{"area": Vector2(30, 50), "wild": Vector2(200, 160), "life": 0.34, "fall": 0.2}
	)
	var goal := targets[0] if style != CardEnums.EffectVisualStyle.PULSE else hand()
	face.at(0.44).fly(goal, 0.24, SandActor.SOFT, 60.0).meanwhile().grow(0.6, 0.24).crumble(0.10)
	tail(face, 0.44, 0.24, 130, {"area": Vector2(20, 24)})
