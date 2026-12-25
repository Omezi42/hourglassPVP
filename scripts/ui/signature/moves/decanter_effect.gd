extends SandPlay
## デカンタの効果(GameDesign.md 9章): 設置で、駒の頭上に砂のデカンタが現れ、味方の駒の砂が筋になって
## 口へ吸い上げられてくすんだ波紋が縮み、続いてデカンタが傾いて葡萄酒の色の砂を駒へ注ぐ


func _init() -> void:
	hit = .42
	total = .64
	up = 140.0


func open() -> void:
	var wine := hues(UiPalette.WINE)
	var hang := near(0, 92)
	var bottle := actor(108.0, hang, {"source": from, "pivot": Vector2(0, 0.1)})
	bottle.form(0.12)
	var way := side_of(0)
	if style != CardEnums.EffectVisualStyle.DESCEND:
		flow(
			over(0, 0),
			hang + Vector2(0, -50) * zoom,
			0.12,
			0.32,
			230,
			60.0,
			{"hue": wine, "area": Vector2(36, 44), "spread": Vector2(5, 5), "lag": 0.5, "size": 3.6}
		)
		bottle.at(0.20).size(Vector2(1.08, 0.96), 0.22).size(Vector2.ONE, 0.06)
	bottle.at(0.42).turn(-way * 2.1, 0.08, SandActor.OUT).at(0.56).crumble(0.08, Vector2.ZERO, 60.0)
	jet(
		hang + Vector2(-way * 40.0, 28) * zoom,
		0.46,
		0.12,
		110,
		Vector2(way * 110.0, 240),
		{
			"hue": wine,
			"area": Vector2(5, 5),
			"wild": Vector2(30, 50),
			"floor": foot.y + 4.0,
			"size": 3.8,
			"life": 0.36
		}
	)
