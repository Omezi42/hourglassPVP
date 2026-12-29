extends SandPlay
## プロミスの効果(GameDesign.md 9章): 設置のドローで、駒の頭上で砂の握手が2度振られ、
## 握った手から札が3枚続けて自分の山札へ飛ぶ。余砂の代償では、小山の上の握手が左右に離れて崩れ、赤い砂が自分の体力の溝
## へ流れて打ち当たる


func _init() -> void:
	hit = .40
	total = .62
	up = 100.0


func forms() -> Array:
	return [
		SandShape.of(card), SandForms.half(card, -1.0), SandForms.half(card, 1.0), SandForms.slip()
	]


func open() -> void:
	if style == CardEnums.EffectVisualStyle.PULSE:
		var hang := near(0, 84)
		var hands := actor(96.0, hang, {"source": from})
		hands.form(0.10).at(0.08)
		for i in 2:
			hands.by(Vector2(0, 14), 0.05, SandActor.IN).by(Vector2(0, -14), 0.07, SandActor.OUT)
		hands.at(0.42).crumble(0.20, Vector2.ZERO, 80.0)
		for i in 3:
			deal(hang, 0.12 + 0.07 * i, 0.20 - 0.03 * i)
		return
	for i in 2:
		var way := -1.0 if i == 0 else 1.0
		var palm := actor(104.0, near(0, 0), {"shape": forms()[1 + i], "source": foot})
		(
			palm
			. form(0.10)
			. at(0.12)
			. by(Vector2(way * 40.0, 0), 0.12, SandActor.OUT)
			. meanwhile()
			. turn(way * 0.4, 0.12)
			. at(0.22)
			. crumble(0.26, Vector2(way * 40.0, 0), 90.0)
		)
	flow(
		near(0, 0),
		targets[0],
		0.14,
		0.26,
		260,
		40.0,
		{
			"hue": hues(UiPalette.SEAL_WAX),
			"area": Vector2(16, 16),
			"spread": Vector2(20, 5),
			"lag": 0.4,
			"size": 4.2
		}
	)
