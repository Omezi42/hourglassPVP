extends SandPlay
## フォージャーの効果(GameDesign.md 9章): 相手が砂術を使うたび、駒の頭上に砂の札が広がって羽根ペンが
## 上から3行を写し取り、書き上がった札が自分の手札へ飛ぶ


func _init() -> void:
	hit = .72
	total = .94
	up = 134.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var hang := near(0, 86)
	var sheet := actor(96.0, hang, {"shape": forms()[1], "source": from})
	(
		sheet
		. form(0.14)
		. at(0.50)
		. grow(1.1, 0.04)
		. grow(1.0, 0.04)
		. at(0.54)
		. fly(hand(), 0.18, SandActor.SOFT, 50.0)
		. meanwhile()
		. grow(0.6, 0.18)
		. crumble(0.10)
	)
	tail(sheet, 0.54, 0.18, 70)
	var quill := actor(
		72.0, hang + Vector2(-20, -22) * zoom, {"source": from, "pivot": Vector2(-0.44, 0.46)}
	)
	quill.form(0.12)
	for i in 3:
		var y := -22.0 + 20.0 * i
		var row := span(hang + Vector2(-22, y) * zoom, hang + Vector2(22, y) * zoom)
		var beat := 0.14 + 0.115 * i
		quill.at(beat).fly(row.call(1.0), 0.085, SandActor.EVEN).at(beat).shake(
			Vector2(0, 3), 3.0, 0.085
		)
		if i < 2:
			quill.at(beat + 0.085).fly(hang + Vector2(-22, y + 20.0) * zoom, 0.03)
		line(
			row,
			beat,
			0.085,
			0.50 - beat - 0.05,
			46,
			{"hue": [colors[2]], "area": Vector2(1, 1), "size": 3.0, "wild": Vector2(3, 3)}
		)
	quill.at(0.50).by(Vector2(20, -20), 0.12, SandActor.OUT).crumble(0.16, Vector2.ZERO, 50.0)
