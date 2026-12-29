extends SandPlay
## 大合唱(GameDesign.md 9章): 味方の列を五線の砂が左から右へ横切って伸び、音符が弾みながら渡って、
## 通り過ぎた駒から順に返る


func _init() -> void:
	hit = .70
	total = .92


func open() -> void:
	var order := in_order()
	var left := over(order[0], 30, -150)
	var right := over(order[-1], 30, 150)
	arrive_as(span(left, right), 0.10, 0.60)
	for row in 5:
		var down := Vector2(0, 12.0 * row) * zoom
		line(
			span(left + down, right + down, -10.0),
			0.02 + 0.02 * row,
			0.36,
			0.26,
			300,
			{"area": Vector2(2, 1), "size": 3.4, "wild": Vector2(4, 4)}
		)
	for i in 3:
		var note := actor(
			56.0 - 8.0 * i, left + Vector2(-30.0 * i, 10.0 * i) * zoom, {"source": from}
		)
		note.at(0.02 * i).form(0.10).at(0.10 + 0.05 * i)
		for step in range(1, 5):
			note.fly(
				left.lerp(right, step / 4.0) + Vector2(0, 14.0 * i) * zoom,
				0.15 - 0.01 * i,
				SandActor.EVEN,
				40.0
			)
		note.crumble(0.10)
		tail(note, 0.12 + 0.05 * i, 0.54, 60, {"size": 2.8})
