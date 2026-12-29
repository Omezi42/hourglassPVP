extends SandPlay
## 早回し(GameDesign.md 9章): 対象の頭上に砂の早送りの印が現れて右へ2度弾み、弾むたびに砂粒が足元へ
## 落ちて溜まり、残りが自分の体力の溝へ流れて明るい波紋が広がる


func _init() -> void:
	hit = .60
	total = .82


func open() -> void:
	var origin := from
	for i in targets.size():
		if feet[i] == Vector2.INF:
			flow(origin, targets[i], 0.20, 0.38, 120, 50.0, {"spread": Vector2(16, 4), "lag": 0.4})
			continue
		origin = over(i, 82)
		var badge := actor(82.0, origin, {"source": from})
		badge.form(0.16)
		for step in 2:
			badge.at(0.18 + 0.18 * step).by(Vector2(20, 0), 0.06, SandActor.OUT).by(
				Vector2(-20, 0), 0.10, SandActor.SOFT
			)
			jet(
				over(i, 50),
				0.20 + 0.18 * step,
				0.12,
				80,
				Vector2(0, 300),
				{
					"area": Vector2(9, 5),
					"wild": Vector2(20, 60),
					"floor": base(i).y + 4.0,
					"size": 3.6,
					"life": 0.45
				}
			)
		badge.at(0.58).crumble(0.24, Vector2(40, 0), 60.0)
