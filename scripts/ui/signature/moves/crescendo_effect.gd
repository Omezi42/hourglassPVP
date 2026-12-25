extends SandPlay
## クレッシェンド(GameDesign.md 9章): 離した位置に砂の拡声器が現れ、音の輪がだんだん大きくなりながら
## 4つ続けて相手の体力の溝へ飛び、最後の一番大きな輪で当たる


func _init() -> void:
	hit = .72
	total = .94


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.06)]


func open() -> void:
	var aim := targets[0] - from
	var horn := actor(120.0, from, {"source": from, "flip": aim.x < 0.0})
	horn.form(0.14)
	for i in 4:
		var leave := 0.12 + 0.12 * i
		horn.at(leave).grow(1.0 + 0.06 * (i + 1), 0.04, SandActor.OUT).grow(1.0, 0.06)
		var wave := actor(40.0 + 26.0 * i, from + aim * 0.1, {"shape": forms()[1]})
		(
			wave
			. grow(0.4, 0.0)
			. at(leave)
			. form(0.04)
			. meanwhile()
			. fly(targets[0], 0.24, SandActor.IN)
			. meanwhile()
			. grow(1.0, 0.24)
			. crumble(0.08, Vector2.ZERO, 0.0)
		)
		tail(wave, leave, 0.24, 20 + 16 * i, {"area": Vector2(10 + 8 * i, 10 + 8 * i)})
	horn.at(0.64).crumble(0.26, Vector2.ZERO, 60.0)
	puff(targets[0], 0.72, 60, Vector2.ZERO, {"wild": Vector2(700, 300), "life": 0.4})
