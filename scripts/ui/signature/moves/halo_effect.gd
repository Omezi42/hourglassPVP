extends SandPlay
## ハローの効果(GameDesign.md 9章): 設置で、対象の頭上に光の輪が降りて回り、足元から透き通った砂の膜
## が左右を昇って頭上で合わさり、包みきったところで明るい波紋が広がる


func _init() -> void:
	hit = .52
	total = .84


func open() -> void:
	var pale := hues(UiPalette.GLASS_TINT)
	var high := Vector2(over(0, 0).x, crest(0, 170).y)
	var brow := Vector2(high.x, crest(0, 92).y)
	var circlet := whirl(230, high, 4.0, Vector2(42, 46), 3.4)
	(
		circlet
		. form(0.16)
		. meanwhile()
		. fly(brow, 0.28, SandActor.OUT)
		. at(0.56)
		. grow(1.25, 0.24)
		. meanwhile()
		. crumble(0.24)
	)
	flow(from, high, 0.0, 0.18, 80, 40.0, {"spread": Vector2(44, 8)})
	for way: float in [-1.0, 1.0]:
		var shell := func(k: float) -> Vector2:
			return over(0, 0) + Vector2(way * 66.0 * cos(PI * (k - 0.5)), 84.0 - 172.0 * k) * zoom
		line(shell, 0.20, 0.30, 0.34, 170, {"hue": pale, "area": Vector2(4, 5), "size": 3.0})
	trace(
		span(over(0, -40, -30), over(0, 70, 30)),
		0.52,
		0.14,
		60,
		Vector2.ZERO,
		{"hue": [Color.WHITE], "area": Vector2(4, 16), "life": 0.16, "fall": 0.0}
	)
