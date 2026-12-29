extends SandPlay
## 背水の陣(GameDesign.md 9章): 砂の面から水の砂が一度手前へ引いていき、引ききったところで大波になっ
## て相手の列へ押し寄せ、波頭が駒すべてへ打ち当たってしぶきが上がる


func _init() -> void:
	hit = .60
	total = .82


func forms() -> Array:
	return [motif("overflow")]


func open() -> void:
	var order := in_order()
	var middle := (base(order[0]) + base(order[-1])) * 0.5
	var wide := absf(base(order[-1]).x - middle.x) / zoom + 90.0
	var toward := 1.0 if middle.y >= from.y else -1.0
	var out_at := middle + Vector2(0, -toward * 150.0) * zoom
	var foam := {
		"hue": water(),
		"area": Vector2(wide, 9),
		"wild": Vector2(60, 50),
		"size": 4.0,
		"life": 0.34,
		"fall": 0.2
	}
	trace(span(middle, out_at), 0.0, 0.28, 260, Vector2(0, -toward * 60.0), foam)
	trace(
		span(out_at, middle),
		0.30,
		0.30,
		520,
		Vector2(0, -170),
		foam.merged({"wild": Vector2(90, 90), "size": 4.4}, true)
	)
	var count := maxi(2, int(wide / 70.0) + 1)
	for i in count:
		var aside := lerpf(-wide * 0.8, wide * 0.8, i / float(count - 1)) * zoom
		var crest := actor(
			112.0,
			out_at + Vector2(aside, 0),
			{
				"shape": forms()[0],
				"source": out_at + Vector2(aside, 30),
				"hue": water(),
				"pivot": Vector2(0, 0.45)
			}
		)
		(
			crest
			. size(Vector2(0.8, 0.2), 0.0)
			. at(0.20)
			. form(0.14)
			. meanwhile()
			. size(Vector2(1.0, 1.05), 0.20, SandActor.OUT)
			. at(0.32)
			. fly(middle + Vector2(aside, 0), 0.28, SandActor.IN)
		)
		crest.at(0.60).crumble(0.20, Vector2(0, toward * 60.0), 90.0)
	for i in targets.size():
		puff(
			over(i, -20),
			0.60,
			60,
			Vector2(0, -330),
			{
				"hue": water(),
				"area": Vector2(40, 10),
				"wild": Vector2(260, 160),
				"floor": base(i).y + 5.0,
				"size": 4.0,
				"life": 0.5
			}
		)
