extends SandPlay
## ディフェクトの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の風見鶏が現れて勢いよく回り、
## 行き過ぎてから相手の駒を指して止まると、赤い砂の糸がまっすぐ走って巻きつき、駒が寝返って波紋が回る


func _init() -> void:
	hit = .86
	total = 1.08
	up = 112.0


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 90)
	var vane := actor(108.0, hang, {"source": from})
	(
		vane
		. form(0.16)
		. at(0.12)
		. flap(4, 0.40, 0.05)
		. size(Vector2(-way * 1.0, 1.0), 0.01)
		. turn(way * 0.16, 0.08, SandActor.OUT)
		. turn(0.0, 0.10)
		. at(0.84)
		. crumble(0.24, Vector2.ZERO, 80.0)
	)
	trace(
		round_path(hang + Vector2(0, 34) * zoom, Vector2(64, 18), 0.0, 3.0),
		0.12,
		0.42,
		150,
		Vector2.ZERO,
		{"hue": hues(UiPalette.WIND), "area": Vector2(3, 3), "fall": 0.0, "life": 0.2}
	)
	var red := {"hue": hues(UiPalette.SIGNAL_RED), "area": Vector2(2, 2), "size": 3.2}
	line(span(hang + Vector2(way * 40.0, 24) * zoom, over(0, 0)), 0.66, 0.10, 0.16, 170, red)
	line(round_path(over(0, 0), Vector2(58, 20), 0.0, 2.5), 0.74, 0.14, 0.14, 190, red)
