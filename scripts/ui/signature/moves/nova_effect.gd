extends SandPlay
## ノヴァの効果(GameDesign.md 9章): 余砂で、小山の上で砂の星がぎゅっと縮み、膨らんで弾け、
## 輪になった砂が砂の面へ広がって相手の駒それぞれへ打ち当たる


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var core := near(0, 0)
	var star := actor(112.0, core, {"source": foot})
	(
		star
		. form(0.12)
		. at(0.08)
		. spin(1.4, 0.20)
		. at(0.12)
		. grow(0.35, 0.14, SandActor.IN)
		. grow(1.9, 0.08, SandActor.OUT)
		. meanwhile()
		. crumble(0.16, Vector2.ZERO, 0.0)
	)
	puff(
		core,
		0.27,
		180,
		Vector2(0, -20),
		{
			"hue": [Color.WHITE, colors[0], colors[1]],
			"wild": Vector2(980, 780),
			"fall": 0.3,
			"size": 4.0,
			"life": 0.45
		}
	)
	for arm in 2:
		trace(
			spiral(foot, PI * arm, 1.5, reach() * 0.7),
			0.27,
			0.24,
			200,
			Vector2(0, -50),
			{"area": Vector2(9, 5), "wild": Vector2(40, 40), "size": 3.6, "life": 0.28}
		)
	for i in targets.size():
		trace(
			span(core, targets[i]),
			0.30,
			0.24,
			170,
			Vector2.ZERO,
			{
				"hue": [Color.WHITE, colors[0], colors[1]],
				"area": Vector2(9, 9),
				"wild": Vector2(40, 40),
				"fall": 0.0,
				"size": 3.8,
				"life": 0.26
			}
		)
