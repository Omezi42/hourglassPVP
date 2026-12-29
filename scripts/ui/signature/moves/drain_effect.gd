extends SandPlay
## ドレイン(GameDesign.md 9章): 相手の駒の砂が寄って一粒の大きな雫になり、離した位置まで抜け出してく
## すんだ波紋が縮む。続いてその雫が味方の駒の頭へ落ちて、明るい波紋が広がる


func _init() -> void:
	hit = .46
	total = .68


func open() -> void:
	var takes := style != CardEnums.EffectVisualStyle.DESCEND
	if takes:
		var out := actor(60.0, over(0, 6), {"source": over(0, -20)})
		(
			out
			. at(0.04)
			. form(0.20)
			. at(0.22)
			. size(Vector2(0.8, 1.2), 0.06)
			. at(0.26)
			. fly(from, 0.32, SandActor.SOFT, 40.0)
			. meanwhile()
			. size(Vector2.ONE, 0.2)
			. crumble(0.10, Vector2.ZERO, 40.0)
		)
		flow(
			over(0, 30),
			over(0, 0),
			0.0,
			0.24,
			90,
			0.0,
			{"area": Vector2(46, 50), "spread": Vector2(12, 12), "lag": 0.4}
		)
		tail(out, 0.26, 0.32, 110, {"area": Vector2(10, 12)})
		return
	var drop := actor(60.0, from, {"source": from})
	(
		drop
		. form(0.12)
		. at(0.12)
		. fly(crest(0, 96), 0.18, SandActor.SOFT, 20.0)
		. size(Vector2(0.8, 1.2), 0.04)
		. at(0.34)
		. fly(over(0, 24), 0.12, SandActor.IN)
		. size(Vector2(1.7, 0.4), 0.04)
		. crumble(0.10, Vector2.ZERO, 90.0)
	)
	tail(drop, 0.12, 0.34, 90)
	puff(over(0, 30), 0.46, 50, Vector2(0, -160), {"wild": Vector2(220, 100), "floor": base(0).y})
