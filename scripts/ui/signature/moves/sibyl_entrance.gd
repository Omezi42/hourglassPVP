extends SandPlay
## シビルの登場(GameDesign.md 9章): 登場で、立ち上がると駒の頭上に砂の占い師の姿が浮かんで静かに揺れ
## 、山札へ向けて光の筋が伸び、山札の上に札が1枚浮かんで光ってから薄れる(山札の一番上が見えている印)


func _init() -> void:
	hit = .30
	total = 1.16
	up = 172.0


func sound() -> int:
	return SoundBank.Sfx.SIG_SIBYL


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var seer := actor(104.0, near(0, 172), {"source": near(0, 120)})
	seer.at(0.30).form(0.22).at(0.50).sway(0.07, 2.0, 0.40).at(0.92).crumble(
		0.22, Vector2.ZERO, 40.0
	)
	for way: float in [-1.0, 1.0]:
		var mist := func(k: float) -> Vector2:
			return near(way * (62.0 - 30.0 * k + 14.0 * sin(k * TAU)), 170.0 * k)
		trace(
			mist,
			0.28,
			0.32,
			110,
			Vector2(0, -30),
			{"area": Vector2(5, 5), "wild": Vector2(30, 30), "fall": 0.0, "life": 0.4}
		)
	var spot := deck() + Vector2(0, -42) * zoom
	line(
		span(near(0, 184), spot, -40.0), 0.52, 0.18, 0.24, 160, {"area": Vector2(2, 2), "size": 3.0}
	)
	var slip := actor(66.0, spot, {"shape": forms()[1], "source": deck()})
	(
		slip
		. at(0.62)
		. form(0.14)
		. meanwhile()
		. by(Vector2(0, -8), 0.2, SandActor.OUT)
		. at(0.80)
		. size(Vector2(1.12, 1.12), 0.08)
		. size(Vector2.ONE, 0.10)
		. at(0.98)
		. crumble(0.16, Vector2.ZERO, 40.0)
	)
