extends SandPlay
## 鬨の声(GameDesign.md 9章): 離した位置に砂の軍旗が立ってはためき、声の輪が広がって、
## 味方の駒それぞれの足元から炎の砂が燃え立ち、明るい波紋が広がる


func _init() -> void:
	hit = .46
	total = .78


func open() -> void:
	arrive_in_turn(0.36)
	var flag := actor(
		132.0, from + Vector2(-40, 60) * zoom, {"source": from, "pivot": Vector2(-0.38, 0.5)}
	)
	(
		flag
		. size(Vector2(1.0, 0.2), 0.0)
		. form(0.10)
		. meanwhile()
		. size(Vector2.ONE, 0.14, SandActor.OVER)
		. at(0.16)
		. size(Vector2(0.86, 1.0), 0.08)
		. size(Vector2(1.04, 1.0), 0.08)
		. size(Vector2(0.9, 1.0), 0.08)
		. size(Vector2.ONE, 0.08)
		. at(0.50)
		. crumble(0.27, Vector2(40, 0), 60.0)
	)
	for i in 2:
		ring(from, (150.0 + 90.0 * i) * zoom, 0.14 + 0.08 * i)
	for i in targets.size():
		flow(
			from,
			base(i),
			0.12,
			arrival(i) - 0.14,
			70,
			40.0,
			{"hue": fire(), "spread": Vector2(20, 4)}
		)
		jet(
			base(i),
			arrival(i) - 0.02,
			0.16,
			110,
			Vector2(0, -210),
			{
				"hue": fire(),
				"area": Vector2(40, 4),
				"wild": Vector2(60, 90),
				"fall": 0.0,
				"size": 3.8,
				"life": 0.4
			}
		)
