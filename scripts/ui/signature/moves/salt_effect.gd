extends SandPlay
## ソルトの効果(GameDesign.md 9章): 落砂で、砂の塩入れが対象の頭上へ舞って逆さになり、
## 2度振られるたびに白い結晶がぱらぱらと降って、明るい波紋が広がる


func _init() -> void:
	hit = .68
	total = 1.0


func open() -> void:
	var pale := [Color.WHITE, UiPalette.CRYSTAL, colors[0]]
	var way := side_of(0)
	var hold := crest(0, 128)
	var shaker := actor(74.0, near(0, 60), {"source": from})
	shaker.form(0.16).at(0.10).fly(hold, 0.24, SandActor.SOFT, 24.0).meanwhile().turn(
		way * 2.7, 0.24
	)
	(
		shaker
		. at(0.36)
		. by(Vector2(0, 16), 0.06, SandActor.IN)
		. by(Vector2(0, -16), 0.06)
		. by(Vector2(0, 16), 0.06, SandActor.IN)
		. by(Vector2(0, -16), 0.06)
	)
	shaker.at(0.66).crumble(0.26, Vector2.ZERO, 90.0)
	tail(shaker, 0.10, 0.24, 60)
	for i in 2:
		puff(
			hold + Vector2(0, 40) * zoom,
			0.42 + 0.12 * i,
			60,
			Vector2((over(0, 0).x - hold.x) * 3.0 / zoom, 170),
			{
				"hue": pale,
				"area": Vector2(14, 4),
				"wild": Vector2(110, 90),
				"size": 3.8,
				"floor": base(0).y + 4.0,
				"life": 0.6
			}
		)
