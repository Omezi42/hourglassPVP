extends SandPlay
## 汲み上げ(GameDesign.md 9章): 離した位置に砂のスポイトが現れて相手の駒へ先を差し、
## ゴムの球が縮んで膨らむと砂が吸い上がってくすんだ波紋が縮む。続いてスポイトが味方の駒の頭上へ移り、
## 雫を2粒落として明るい波紋が広がる


func _init() -> void:
	hit = .60
	total = .82


func forms() -> Array:
	return [SandShape.of(card), motif("drip", SandShape.COARSE)]


func open() -> void:
	var takes := style != CardEnums.EffectVisualStyle.DESCEND
	var tip := over(0, 10) if takes else over(0, 56)
	var lean := wrapf(tip.angle_to_point(from) + PI * 0.75, -PI, PI) if takes else -0.3
	var bulb := tip + tip.direction_to(from) * 120.0 * zoom
	var tube := actor(124.0, from, {"source": from, "pivot": Vector2(0.44, 0.44)})
	tube.form(0.12).at(0.08).fly(tip, 0.20, SandActor.SOFT, 20.0).meanwhile().turn(lean, 0.20)
	if takes:
		tube.at(0.30).size(Vector2(0.9, 0.9), 0.08, SandActor.IN).size(
			Vector2(1.08, 1.08), 0.16, SandActor.OUT
		)
		flow(
			over(0, 0),
			bulb,
			0.36,
			0.26,
			210,
			0.0,
			{"area": Vector2(40, 42), "spread": Vector2(8, 8), "lag": 0.45, "size": 3.6}
		)
		tube.at(0.60).by((from - tip).normalized() * 24.0, 0.10, SandActor.OUT).crumble(
			0.12, Vector2.ZERO, 40.0
		)
		return
	for i in 2:
		var leave := 0.34 + 0.12 * i
		tube.at(leave).size(Vector2(0.9, 0.96), 0.04).size(Vector2.ONE, 0.07)
		var drop := actor(26.0, tip + Vector2(0, 8) * zoom, {"shape": forms()[1]})
		(
			drop
			. at(leave - 0.06)
			. form(0.05)
			. at(leave + 0.02)
			. fly(over(0, 20), 0.12, SandActor.IN)
			. size(Vector2(1.6, 0.4), 0.03)
			. crumble(0.08, Vector2.ZERO, 80.0)
		)
		puff(
			over(0, 16),
			leave + 0.14,
			26,
			Vector2(0, -140),
			{"wild": Vector2(180, 80), "floor": base(0).y}
		)
	tube.at(0.62).crumble(0.20, Vector2.ZERO, 60.0)
