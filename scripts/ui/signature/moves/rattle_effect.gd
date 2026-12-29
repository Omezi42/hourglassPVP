extends SandPlay
## ラトルの効果(GameDesign.md 9章): 設置で、駒の頭上で砂の鈴が左右に3度振れ、振れるたびに音の輪が砂
## の面を走って、味方の駒それぞれへ砂粒が1つずつ降りて明るい波紋が広がる


func _init() -> void:
	hit = .68
	total = 1.0
	up = 156.0


func open() -> void:
	arrive_in_turn(0.58)
	var bell := actor(92.0, near(0, 90), {"source": from, "pivot": Vector2(0, 0.1)})
	(
		bell
		. form(0.16)
		. at(0.12)
		. sway(0.75, 3.0, 0.48)
		. meanwhile()
		. shake(Vector2(16, 0), 3.0, 0.48)
		. at(0.62)
		. crumble(0.30, Vector2.ZERO, 70.0)
	)
	for i in 3:
		ring(foot, (90.0 + 34.0 * i) * zoom, 0.14 + 0.15 * i)
		puff(
			near(-40.0 if i % 2 == 0 else 40.0, 80),
			0.16 + 0.15 * i,
			16,
			Vector2(-160.0 if i % 2 == 0 else 160.0, -60),
			{"life": 0.3}
		)
	for i in targets.size():
		var bead := actor(17.0, over(i, 118), {"shape": SandForms.disc()})
		(
			bead
			. at(arrival(i) - 0.26)
			. form(0.08)
			. at(arrival(i) - 0.16)
			. fly(over(i, 30), 0.16, SandActor.IN)
			. crumble(0.06)
		)
		tail(bead, arrival(i) - 0.16, 0.16, 18, {"area": Vector2(3, 3), "size": 2.4})
