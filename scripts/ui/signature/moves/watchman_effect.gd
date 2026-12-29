extends SandPlay
## ウォッチマンの効果(GameDesign.md 9章): 相手が砂時計を出すたび、駒の頭上の砂の双眼鏡が相手の駒へ向
## き、二筋の光の砂が駒を捉えて交わり、砂がはじける


func _init() -> void:
	hit = .34
	total = .56
	up = 100.0


func open() -> void:
	var hang := near(0, 86)
	var glass := actor(88.0, hang, {"source": from})
	glass.form(0.10).at(0.06).turn(side_of(0) * 0.2, 0.08, SandActor.OUT).at(0.34).crumble(
		0.22, Vector2.ZERO, 80.0
	)
	for way: float in [-1.0, 1.0]:
		var lens := hang + Vector2(way * 24.0, 14) * zoom
		trace(
			span(lens, over(0, 0, way * 22.0)),
			0.14,
			0.18,
			130,
			Vector2.ZERO,
			{
				"hue": [Color.WHITE, UiPalette.FUSE_SPARK, UiPalette.EMBER],
				"area": Vector2(6, 6),
				"wild": Vector2(22, 22),
				"fall": 0.0,
				"life": 0.24,
				"size": 3.6
			}
		)
	line(
		round_path(over(0, 0), Vector2(48, 48)), 0.24, 0.10, 0.10, 110, {"hue": fire(), "size": 3.2}
	)
