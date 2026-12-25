extends SandPlay
## キーの効果(GameDesign.md 9章): 砂の鍵が対象の胸へ差し込まれ、1/4回転したところで対象が返る。
## 続く総量+3では、鍵穴から明るい砂があふれて明るい波紋が広がる


func _init() -> void:
	hit = .30
	total = .62


func open() -> void:
	if style == CardEnums.EffectVisualStyle.SPIN:
		var hole := over(0, 6)
		var way := -side_of(0) if absf(targets[0].x - from.x) > 1.0 else 1.0
		var key := actor(
			96.0, hole + Vector2(60, -60) * zoom, {"source": from, "pivot": Vector2(-0.34, 0.34)}
		)
		key.form(0.12).at(0.10).fly(hole, 0.08, SandActor.IN).at(0.19).turn(
			way * PI * 0.5, 0.11, SandActor.SOFT
		)
		key.at(0.36).crumble(0.22, Vector2.ZERO, 60.0)
		puff(hole, 0.18, 24, Vector2(90, -90))
		return
	jet(
		over(0, 6),
		0.0,
		0.30,
		170,
		Vector2(0, -170),
		{
			"area": Vector2(5, 5),
			"wild": Vector2(170, 90),
			"floor": base(0).y + 4.0,
			"size": 3.6,
			"life": 0.55
		}
	)
