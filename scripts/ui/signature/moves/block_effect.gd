extends SandPlay
## ブロックの効果(GameDesign.md 9章): 余砂で、小山の上に砂のブロックが組み上がってまん中から割れ、
## 片方は崩れ落ち、もう片方が札になって自分の山札へ飛ぶ


func _init() -> void:
	hit = .70
	total = .92


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0), SandForms.slip()]


func open() -> void:
	var hold := near(0, -6)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var piece := actor(112.0, hold, {"shape": forms()[i], "source": foot})
		(
			piece
			. form(0.20)
			. at(0.20)
			. shake(Vector2(2, 0), 3.0, 0.08)
			. at(0.28)
			. by(Vector2(way * 18.0, 0 if i == 1 else 14), 0.10, SandActor.OUT)
			. meanwhile()
			. turn(way * 0.24, 0.12)
		)
		piece.at(0.36).crumble(0.12 if i == 1 else 0.30, Vector2.ZERO, 0.0 if i == 1 else 90.0)
	puff(hold, 0.28, 46, Vector2(0, -90), {"area": Vector2(4, 50), "wild": Vector2(300, 140)})
	deal(hold + Vector2(46, 0) * zoom, 0.44, 0.26)
