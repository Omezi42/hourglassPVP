extends SandPlay
## 封砂(GameDesign.md 9章): 札の砂が対象の上で重い錠の印になり、ひと息ためて押しつけられ、
## つぶれた所から能力の色の砂がにじみ出て昇っていく


func _init() -> void:
	hit = .58
	total = .80


func open() -> void:
	var press := over(0, 6)
	var stamp := actor(112.0, over(0, 44), {"source": from})
	stamp.form(0.26).at(0.24).by(Vector2(0, -18), 0.14, SandActor.OUT).fly(
		press, 0.10, SandActor.IN
	)
	(
		stamp
		. at(0.48)
		. size(Vector2(1.18, 0.78), 0.05)
		. size(Vector2.ONE, 0.10, SandActor.OVER)
		. at(0.62)
		. crumble(0.18, Vector2.ZERO, 40.0)
	)
	flow(from, over(0, 44), 0.0, 0.24, 110, 40.0, {"spread": Vector2(40, 40)})
	for way: float in [-1.0, 1.0]:
		puff(
			over(0, -20, way * 40.0),
			0.49,
			36,
			Vector2(way * 300.0, -30),
			{"wild": Vector2(140, 100), "size": 3.6}
		)
