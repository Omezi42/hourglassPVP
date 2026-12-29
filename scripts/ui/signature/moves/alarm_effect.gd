extends SandPlay
## アラームの効果(GameDesign.md 9章): 設置で、駒の頭上で砂の目覚まし時計が激しく震えて鳴り続け、
## くすんだ音の輪が相手の駒それぞれへ続けて飛び、届いた駒でくすんだ波紋が縮む


func _init() -> void:
	hit = .56
	total = .78
	up = 146.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.07)]


func open() -> void:
	var hang := near(0, 88)
	var clock := actor(98.0, hang, {"source": from})
	(
		clock
		. form(0.12)
		. at(0.10)
		. shake(Vector2(7, 3), 16.0, 0.44)
		. meanwhile()
		. sway(0.14, 9.0, 0.44)
		. at(0.56)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	for i in targets.size():
		for beat in 2:
			var leave := 0.14 + 0.15 * beat
			var wave := actor(
				64.0 + 16.0 * beat,
				hang,
				{"shape": forms()[1], "hue": [colors[1], colors[2], colors[2]]}
			)
			(
				wave
				. grow(0.4, 0.0)
				. at(leave)
				. form(0.04)
				. meanwhile()
				. fly(over(i, 0), 0.27, SandActor.SOFT)
				. meanwhile()
				. grow(1.0, 0.27)
				. crumble(0.07, Vector2.ZERO, 0.0)
			)
