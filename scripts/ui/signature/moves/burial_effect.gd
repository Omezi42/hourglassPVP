extends SandPlay
## 砂葬(GameDesign.md 9章): 対象の真上から砂が降り積もって墓石の形になり、覆いきったところで重く沈ん
## で砕ける。続くドローでは、離した位置の砂が札になって自分の山札へ飛ぶ


func _init() -> void:
	hit = .50
	total = .72


func open() -> void:
	if style == CardEnums.EffectVisualStyle.PULSE:
		flow(from + Vector2(-60, 20) * zoom, from, 0.0, 0.16, 60, 20.0, {"spread": Vector2(20, 20)})
		deal(from, 0.18, 0.32)
		return
	var sky := Vector2(over(0, 0).x, crest(0, 150).y)
	var stone := actor(172.0, base(0), {"source": sky, "pivot": Vector2(0, 0.46)})
	(
		stone
		. form(0.34)
		. at(0.40)
		. by(Vector2(0, -12), 0.05)
		. by(Vector2(0, 16), 0.05, SandActor.IN)
		. at(0.50)
		. crumble(0.20, Vector2.ZERO, 90.0)
	)
	jet(
		sky,
		0.0,
		0.28,
		200,
		Vector2(0, 300),
		{"area": Vector2(52, 10), "wild": Vector2(40, 90), "floor": base(0).y + 4.0, "size": 4.0}
	)
	puff(
		base(0),
		0.50,
		60,
		Vector2(0, -150),
		{
			"hue": dust(base(0)),
			"area": Vector2(56, 5),
			"wild": Vector2(320, 100),
			"floor": base(0).y + 5.0
		}
	)
