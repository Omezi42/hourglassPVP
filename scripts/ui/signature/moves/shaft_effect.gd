extends SandPlay
## シャフトの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のトロッコが据わり、山札から砂の札が3枚続
## けて飛んできて積み込まれるたびに弾み、3枚目で砂を跳ね上げて走り去る


func _init() -> void:
	hit = .70
	total = .92
	up = 89.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var way := -signf(deck().x - from.x)
	var hang := near(0, 84)
	var cart := actor(100.0, hang, {"source": from})
	cart.form(0.14)
	var bed := hang + Vector2(0, -26) * zoom
	for i in 3:
		var get_in := 0.36 + 0.14 * i
		var slip := deal(deck(), get_in - 0.24, 0.24, bed)
		cart.at(get_in).size(Vector2(1.08, 0.90), 0.03, SandActor.IN).size(
			Vector2.ONE, 0.09, SandActor.OVER
		)
		puff(bed, get_in, 24, Vector2(0, -160), {"area": Vector2(24, 4), "wild": Vector2(150, 90)})
	cart.at(0.72).by(Vector2(way * 70.0, 0), 0.20, SandActor.IN).at(0.76).crumble(
		0.16, Vector2(way * 60.0, 0), 60.0
	)
