extends SandPlay
## サイフォンの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の注射器が現れて相手の駒へ針を刺し、
## 砂を吸い上げてくすんだ波紋が縮む。続いて注射器が味方の駒へ針を向けて押し込み、明るい波紋が広がる


func _init() -> void:
	hit = .58
	total = .80
	up = 90.0


func open() -> void:
	var takes := style != CardEnums.EffectVisualStyle.DESCEND
	var hang := near(0, 90)
	var aim := (targets[0] - hang).angle() - PI * 0.75
	var needle := actor(104.0, hang, {"source": from, "pivot": Vector2(-0.42, 0.42)})
	var tip := over(0, 14)
	needle.form(0.12).at(0.08).turn(wrapf(aim, -PI, PI), 0.12)
	needle.at(0.18).fly(tip, 0.16, SandActor.IN)
	if takes:
		needle.at(0.36).shake(Vector2(2, 2), 8.0, 0.22)
		var body := hang.direction_to(tip) * -52.0 * zoom + tip
		flow(
			over(0, 0),
			body,
			0.34,
			0.26,
			190,
			0.0,
			{"area": Vector2(40, 40), "spread": Vector2(10, 10), "lag": 0.4, "size": 3.6}
		)
		needle.at(0.60).by((hang - tip) * 0.3 / zoom, 0.14, SandActor.OUT).crumble(0.10)
	else:
		needle.at(0.38).size(Vector2(0.9, 0.9), 0.18, SandActor.IN)
		jet(
			tip,
			0.40,
			0.18,
			130,
			Vector2(0, 160),
			{"area": Vector2(6, 6), "wild": Vector2(120, 60), "floor": base(0).y, "size": 3.6}
		)
		needle.at(0.60).crumble(0.20, Vector2.ZERO, 60.0)
