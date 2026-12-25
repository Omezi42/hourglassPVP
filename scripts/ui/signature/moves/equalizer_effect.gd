extends SandPlay
## イコライザーの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のイコライザーの棒が並んで上下に跳ね、
## 多いぶんの数だけ棒が抜けて相手の駒へ落ち、当たった駒が砕ける


func _init() -> void:
	hit = .58
	total = .80
	up = 150.0


func forms() -> Array:
	return [
		SandForms.part(card, "c0", func(at: Vector2) -> bool: return at.x < -0.29),
		SandForms.part(
			card, "c1", func(at: Vector2) -> bool: return at.x >= -0.29 and at.x < -0.09
		),
		SandForms.part(card, "c2", func(at: Vector2) -> bool: return at.x >= -0.09 and at.x < 0.10),
		SandForms.part(card, "c3", func(at: Vector2) -> bool: return at.x >= 0.10 and at.x < 0.29),
		SandForms.part(card, "c4", func(at: Vector2) -> bool: return at.x >= 0.29),
		SandForms.bar(0.24)
	]


func open() -> void:
	var floor_at := near(0, 46)
	for i in 5:
		var column := actor(
			96.0, floor_at, {"shape": forms()[i], "source": from, "pivot": Vector2(0, 0.5)}
		)
		column.form(0.12)
		for beat in 4:
			column.at(0.06 + 0.08 * beat).size(
				Vector2(1.0, [0.5, 1.05, 0.7, 1.1][(beat + i * 2) % 4]), 0.08, SandActor.SOFT
			)
		column.at(0.44).crumble(0.28, Vector2.ZERO, 80.0)
	for i in targets.size():
		var pillar := actor(104.0, near(0, 100), {"shape": forms()[5], "source": near(0, 80)})
		(
			pillar
			. at(0.20)
			. form(0.08)
			. at(0.26)
			. fly(over(i, 50), 0.18, SandActor.SOFT, 20.0)
			. at(0.48)
			. fly(over(i, -8), 0.10, SandActor.IN)
		)
		pillar.at(0.58).size(Vector2(1.5, 0.7), 0.05).at(0.58).crumble(0.18, Vector2.ZERO, 60.0)
		tail(pillar, 0.26, 0.18, 50, {"area": Vector2(8, 30)})
