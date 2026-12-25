extends SandPlay
## ハスクの効果(GameDesign.md 9章): 余砂で、小山から砂の抜け殻が起き上がって左右に割れ、
## 中に残っていた明るい砂が弧を描いて対象へ流れ込み、明るい波紋が広がる


func _init() -> void:
	hit = .64
	total = .96


func forms() -> Array:
	return [SandForms.half(card, -1.0), SandForms.half(card, 1.0)]


func open() -> void:
	var stand := near(0, 10)
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var shell := actor(116.0, stand, {"shape": forms()[i], "source": foot})
		shell.form(0.20).at(0.20).shake(Vector2(2, 0), 4.0, 0.10).at(0.30).by(
			Vector2(way * 26.0, 6), 0.14, SandActor.OUT
		)
		shell.meanwhile().turn(way * 0.5, 0.20).at(0.46).crumble(0.36, Vector2(way * 10.0, 0), 70.0)
	puff(stand, 0.30, 50, Vector2(0, -120), {"area": Vector2(4, 44), "wild": Vector2(260, 160)})
	flow(
		stand,
		over(0, 34),
		0.30,
		0.34,
		220,
		70.0,
		{"area": Vector2(8, 34), "size": 3.8, "lag": 0.45}
	)
