extends SandPlay
## ジェイラーの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の看守が現れて腕を振るうように傾き、
## 砂の鍵を相手の側へ投げ、届いた先で鍵が半回転して錠が下り、砂の波紋が広がる


func _init() -> void:
	hit = .62
	total = .84
	up = 110.0


func forms() -> Array:
	return [SandShape.of(card), motif("key")]


func open() -> void:
	var hang := near(0, 86)
	var way := side_of(0)
	var guard_man := actor(100.0, hang, {"source": from, "pivot": Vector2(0, 0.42)})
	(
		guard_man
		. by(Vector2(0, 30), 0.0)
		. form(0.14)
		. at(0.12)
		. turn(-way * 0.16, 0.10)
		. turn(way * 0.14, 0.08, SandActor.OUT)
		. turn(0.0, 0.12)
		. at(0.58)
		. crumble(0.24, Vector2.ZERO, 80.0)
	)
	var key := actor(56.0, hang, {"shape": forms()[1], "hue": hues(UiPalette.STEEL)})
	(
		key
		. at(0.18)
		. form(0.08)
		. at(0.24)
		. fly(targets[0], 0.24, SandActor.SOFT, 60.0)
		. meanwhile()
		. spin(way * TAU, 0.24)
		. at(0.52)
		. spin(way * PI * 0.5, 0.10, SandActor.OVER)
		. at(0.66)
		. crumble(0.16)
	)
	tail(key, 0.24, 0.24, 80, {"hue": hues(UiPalette.STEEL)})
	puff(
		targets[0],
		0.62,
		40,
		Vector2.ZERO,
		{"hue": [Color.WHITE, UiPalette.STEEL], "wild": Vector2(280, 180), "life": 0.26}
	)
