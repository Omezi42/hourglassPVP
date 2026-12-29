extends SandPlay
## 時間停止(GameDesign.md 9章): 相手の駒それぞれの前に砂の停止の盤がぴたりと張りついて止まり、
## 足元から砂粒が静かに昇って、盤が砂になって昇っていく


func _init() -> void:
	hit = .26
	total = .96


func open() -> void:
	var pale := hues(UiPalette.CRYSTAL)
	for i in targets.size():
		var plate := actor(96.0, over(i, 0), {"source": over(i, -60), "hue": pale})
		plate.grow(1.35, 0.0).form(0.18).meanwhile().grow(1.0, 0.16, SandActor.IN).at(0.62).crumble(
			0.34, Vector2(0, -30), -60.0
		)
		jet(
			base(i),
			0.28,
			0.44,
			110,
			Vector2(0, -150),
			{
				"hue": colors,
				"area": Vector2(34, 4),
				"wild": Vector2(16, 40),
				"fall": -0.05,
				"size": 3.6,
				"life": 0.6
			}
		)
