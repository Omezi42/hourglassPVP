extends SandPlay
## ルアーの効果(GameDesign.md 9章): 設置で、駒の頭上から砂の疑似餌が糸を引いて投げられ、
## 相手の駒へ掛かって輪が弾け、糸がぴんと張って駒が寝返り、波紋が回る


func _init() -> void:
	hit = .84
	total = 1.06
	up = 112.0


func open() -> void:
	var way := side_of(0)
	var hang := near(-way * 20.0, 100)
	var bait := actor(76.0, hang, {"source": from, "flip": way > 0.0})
	(
		bait
		. form(0.14)
		. at(0.12)
		. by(Vector2(-way * 40.0, 10), 0.12, SandActor.OUT)
		. meanwhile()
		. turn(-way * 0.6, 0.12)
		. at(0.26)
		. fly(over(0, 0), 0.28, SandActor.SOFT, 90.0)
		. meanwhile()
		. turn(way * 0.4, 0.28)
	)
	(
		bait
		. at(0.58)
		. shake(Vector2(6, 3), 5.0, 0.20)
		. at(0.82)
		. by((hang - targets[0]) * 0.12 / zoom, 0.06, SandActor.OUT)
		. crumble(0.16, Vector2.ZERO, 50.0)
	)
	tail(bait, 0.26, 0.28, 100, {"area": Vector2(8, 8)})
	puff(over(0, 0), 0.54, 50, Vector2(0, -80), {"wild": Vector2(320, 240)})
	var cord := {"hue": hues(UiPalette.SIGNAL_RED), "area": Vector2(1, 1), "size": 2.8}
	for i in 3:
		line(span(hang, over(0, 0), 50.0 - 25.0 * i), 0.52 + 0.10 * i, 0.06, 0.10, 170, cord)
	line(round_path(over(0, 0), Vector2(56, 20), 0.0, 2.0), 0.70, 0.14, 0.14, 160, cord)
