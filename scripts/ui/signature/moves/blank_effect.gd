extends SandPlay
## ブランクの効果(GameDesign.md 9章): 設置で、四方から砂の山形が対象へ寄って挟みこみ、
## くるりと回って拭い取ると、能力の色の砂がはがれて昇っていく


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var wipe := actor(230.0, over(0, 0), {"source": from})
	wipe.form(0.24).at(0.10).grow(0.62, 0.30, SandActor.IN).at(0.40).turn(
		PI * 0.5, 0.18, SandActor.SOFT
	)
	wipe.at(0.56).grow(0.9, 0.16, SandActor.OUT).meanwhile().crumble(0.18, Vector2(0, -20), 0.0)
	flow(from, over(0, 0), 0.0, 0.24, 80, 30.0, {"spread": Vector2(90, 80)})
	trace(
		round_path(over(0, 0), Vector2(52, 52), 0.0, 1.0),
		0.38,
		0.18,
		120,
		Vector2(0, -50),
		{"wild": Vector2(60, 60), "fall": -0.1, "life": 0.45}
	)
