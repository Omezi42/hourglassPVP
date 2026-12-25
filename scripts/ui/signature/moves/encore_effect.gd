extends SandPlay
## アンコールの効果(GameDesign.md 9章): 設置で、駒の頭上で砂の手が3回手拍子を打ち、
## 最後の一拍で散った砂が音符になって自分の体力の溝へ跳ねていく


func _init() -> void:
	hit = .76
	total = 1.06
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), motif("chorus", SandShape.COARSE)]


func open() -> void:
	var hang := near(0, 90)
	var hands := actor(100.0, hang, {"source": from})
	hands.form(0.14)
	for i in 3:
		var beat := 0.16 + 0.12 * i
		hands.at(beat).size(Vector2(0.82, 1.08), 0.04, SandActor.IN).size(
			Vector2.ONE, 0.07, SandActor.OVER
		)
		puff(
			hang,
			beat + 0.04,
			22 + 12 * i,
			Vector2(0, -70),
			{"area": Vector2(8, 26), "wild": Vector2(360, 160), "life": 0.3}
		)
	hands.at(0.58).crumble(0.30, Vector2.ZERO, 70.0)
	var note := actor(36.0, hang, {"shape": forms()[1], "hue": [Color.WHITE, colors[0], colors[1]]})
	(
		note
		. at(0.42)
		. form(0.06)
		. at(0.46)
		. fly(hang.lerp(targets[0], 0.5), 0.15, SandActor.SOFT, 50.0)
		. fly(targets[0], 0.15, SandActor.SOFT, 34.0)
		. crumble(0.08)
	)
	tail(note, 0.46, 0.30, 80)
