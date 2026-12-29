extends SandPlay
## ホロスコープの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の星が一つずつ灯って線でつながり星座に
## なり、山札の札が1枚落ちて砂に還る。続く1ダメージでは、星座の星が一つ流れて対象の駒へ落ちる


func _init() -> void:
	hit = .66
	total = .88
	up = 93.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip(), motif("twin", SandShape.COARSE)]


func open() -> void:
	var hang := near(0, 92)
	var stars := actor(112.0, hang, {"source": from})
	if style == CardEnums.EffectVisualStyle.STRIKE:
		stars.form(0.12).at(0.30).crumble(0.30, Vector2.ZERO, 50.0)
		var star := actor(
			40.0,
			hang + Vector2(28, -44) * zoom,
			{"shape": forms()[2], "hue": [Color.WHITE, colors[0], colors[1]]}
		)
		(
			star
			. at(0.14)
			. form(0.06)
			. at(0.18)
			. grow(1.5, 0.10, SandActor.OUT)
			. at(0.30)
			. fly(over(0, 0), 0.36, SandActor.IN, 60.0)
			. meanwhile()
			. spin(TAU, 0.36)
			. crumble(0.06)
		)
		tail(star, 0.30, 0.36, 170, {"size": 3.6})
		return
	for i in 5:
		var at := hang + Vector2.from_angle(TAU * i * 0.4 - PI * 0.5) * 46.0 * zoom
		puff(
			at,
			0.04 + 0.06 * i,
			12,
			Vector2.ZERO,
			{"wild": Vector2(110, 110), "life": 0.24, "fall": 0.0, "hue": [Color.WHITE, colors[0]]}
		)
	stars.at(0.10).form(0.30).at(0.42).turn(0.2, 0.24).at(0.66).crumble(0.22, Vector2.ZERO, 60.0)
	var slip := actor(62.0, deck(), {"shape": forms()[1]})
	(
		slip
		. at(0.36)
		. form(0.10)
		. at(0.44)
		. by(Vector2(0, -26), 0.12, SandActor.OUT)
		. turn(0.5, 0.12)
		. at(0.60)
		. crumble(0.24, Vector2(30, 0), 90.0)
	)
