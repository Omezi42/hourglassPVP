extends SandPlay
## メイルストロムの効果(GameDesign.md 9章): 設置で、相手の列の砂の面に大きな砂の渦が寝て回り、
## 近い駒から順に砂を渦へ引き込んで(くすんだ波紋が縮む)、集めた砂が駒の頭上へ巻き上がって流れ込む


func _init() -> void:
	hit = .64
	total = .86
	up = 130.0


func sound() -> int:
	return SoundBank.Sfx.SIG_MAELSTROM


func open() -> void:
	arrive_in_turn(0.44)
	var middle := Vector2.ZERO
	var wide := 150.0
	for i in targets.size():
		middle += base(i) / targets.size()
	for i in targets.size():
		wide = maxf(wide, absf(base(i).x - middle.x) / zoom + 90.0)
	var pool := actor(
		minf(wide * 2.0, 460.0), middle, {"source": middle, "flat": 0.34, "alpha": 0.8}
	)
	pool.form(0.20).at(0.0).turn(-TAU * 1.4, 0.70, SandActor.SOFT).at(0.62).crumble(
		0.22, Vector2.ZERO, 40.0
	)
	for arm in 2:
		trace(
			spiral(middle, PI * arm, -2.0, wide * zoom),
			0.06,
			0.50,
			220,
			Vector2(0, -40),
			{
				"hue": water() + colors,
				"area": Vector2(10, 5),
				"wild": Vector2(40, 40),
				"size": 3.8,
				"life": 0.3
			}
		)
	for i in targets.size():
		flow(
			over(i, 0),
			middle,
			arrival(i) - 0.12,
			0.26,
			130,
			20.0,
			{"area": Vector2(34, 44), "spread": Vector2(26, 8), "lag": 0.45, "size": 3.8}
		)
	flow(
		middle,
		from,
		0.46,
		0.36,
		300,
		80.0,
		{"area": Vector2(40, 10), "spread": Vector2(20, 20), "lag": 0.4, "size": 4.0}
	)
