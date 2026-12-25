extends SandPlay
## 砂つぶて(GameDesign.md 9章): 離した位置で砂がひとつかみの拳になって握り固められ、
## 振り投げられた砂つぶてがばらけながら対象へ降り当たる。続くドローでは、残った砂が札になって自分の山札へ飛ぶ


func _init() -> void:
	hit = .50
	total = .72


func open() -> void:
	if style == CardEnums.EffectVisualStyle.PULSE:
		flow(from + Vector2(-50, 30) * zoom, from, 0.0, 0.16, 60, 20.0, {"spread": Vector2(16, 16)})
		deal(from, 0.18, 0.32)
		return
	var aim := (targets[0] - from).normalized()
	var fist := actor(92.0, from, {"source": from})
	(
		fist
		. form(0.14)
		. at(0.12)
		. fly(from - aim * 34.0 * zoom, 0.10, SandActor.OUT)
		. fly(from + aim * 26.0 * zoom, 0.07, SandActor.IN)
		. crumble(0.22, aim * 60.0, 60.0)
	)
	for i in 9:
		var bend := Vector2(-34 + 9 * i, [14, -20, 4, 26, -8, 18, -26, 8, -4][i]) * zoom
		var travel := 0.17 + 0.012 * (i % 4)
		var bit := actor(13.0 + 3.0 * (i % 3), from, {"shape": SandForms.disc()})
		(
			bit
			. at(0.27)
			. form(0.02)
			. at(0.28)
			. fly(targets[0] + bend, travel, SandActor.EVEN, 30.0 + 4.0 * i)
			. crumble(0.05)
		)
		tail(bit, 0.28, travel, 20, {"area": Vector2(3, 3), "size": 2.6})
		puff(targets[0] + bend, 0.28 + travel, 14, Vector2(0, -120), {"wild": Vector2(200, 120)})
