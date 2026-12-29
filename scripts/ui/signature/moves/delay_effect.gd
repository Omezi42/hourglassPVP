extends SandPlay
## ディレイの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂のストップウォッチが現れ、
## 針が一目盛りずつ進んで一度止まり、遅れて動いた瞬間に砂の拍が対象へ跳んで返る


func _init() -> void:
	hit = .74
	total = .96
	up = 150.0


func forms() -> Array:
	return [
		SandForms.part(
			card, "case", func(at: Vector2) -> bool: return (at - Vector2(0, 0.09)).length() > 0.33
		),
		SandForms.thorn(0.18)
	]


func open() -> void:
	var hang := near(0, 88)
	var watch := actor(100.0, hang, {"shape": forms()[0], "source": from})
	watch.form(0.16).at(0.50).shake(Vector2(3, 0), 4.0, 0.10).at(0.66).crumble(
		0.28, Vector2.ZERO, 70.0
	)
	var needle := actor(
		36.0,
		hang + Vector2(0, 9) * zoom,
		{"shape": forms()[1], "source": from, "pivot": Vector2(0, 0.42)}
	)
	needle.form(0.16)
	for i in 3:
		needle.at(0.14 + 0.08 * i).turn(PI * 0.25 * (i + 1), 0.04, SandActor.OVER)
	needle.at(0.50).turn(PI * 1.0, 0.05, SandActor.OVER).at(0.66).crumble(0.2)
	flow(hang, over(0, 20), 0.52, 0.22, 120, 40.0, {"area": Vector2(8, 8), "size": 3.6, "lag": 0.3})
