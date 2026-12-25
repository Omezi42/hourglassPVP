extends SandPlay
## アワーの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の時計が現れて針が1周し、
## 12時を指した瞬間に砂の玉が弾き出されて相手の体力の溝へ飛ぶ


func _init() -> void:
	hit = .76
	total = .98
	up = 170.0


func forms() -> Array:
	return [
		SandForms.trimmed(card, func(_at: Vector2) -> bool: return true),
		SandForms.bar(0.14),
		SandForms.disc()
	]


func open() -> void:
	var hang := near(0, 96)
	var dial := actor(108.0, hang, {"shape": forms()[0], "source": from})
	dial.form(0.18).at(0.50).shake(Vector2(0, 5), 1.0, 0.10).at(0.64).crumble(
		0.28, Vector2.ZERO, 70.0
	)
	var hand := actor(
		42.0,
		hang,
		{
			"shape": forms()[1],
			"pivot": Vector2(0, 0.42),
			"hue": [(colors[2] as Color).darkened(0.5)]
		}
	)
	hand.at(0.10).form(0.10).at(0.16).turn(TAU, 0.34, SandActor.SOFT).at(0.62).crumble(0.16)
	var ball := actor(26.0, near(0, 142), {"shape": forms()[2], "source": hang})
	ball.at(0.46).form(0.06).at(0.52).fly(targets[0], 0.24, SandActor.IN, 24.0).crumble(0.08)
	tail(ball, 0.52, 0.24, 90)
	puff(near(0, 142), 0.52, 30, Vector2(0, -120))
