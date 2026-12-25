extends SandPlay
## 砂へ還す(GameDesign.md 9章): 対象の足元に淡い砂の渦が巻き起こり、細りながら駒を巻き上げて包みきっ
## たところで、駒が縮んで持ち主の手札へ吸い込まれる


func _init() -> void:
	hit = .52
	total = .74


func open() -> void:
	glow_at(0.06, base(0), 130.0, true)
	var eddy := whirl(760, base(0), 176.0, Vector2(74, 50), 2.8)
	eddy.form(0.30).at(0.30).size(Vector2(0.35, 1.05), 0.22, SandActor.IN).at(0.50).crumble(0.18)
	flow(from, base(0), 0.0, 0.20, 110, 30.0, {"spread": Vector2(70, 10)})
	trace(
		round_path(base(0), Vector2(96, 30), 0.0, 1.5),
		0.04,
		0.34,
		150,
		Vector2(0, -160),
		{"wild": Vector2(70, 60), "fall": -0.1, "life": 0.4}
	)
	glow_at(0.42, base(0), 110.0, true)
