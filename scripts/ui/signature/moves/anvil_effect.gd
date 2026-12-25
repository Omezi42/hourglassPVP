extends SandPlay
## アンヴィルの効果(GameDesign.md 9章): 被弾で、駒の頭上に赤く灼けた砂の蹄鉄が現れ、
## 砂の槌が2度打ちつけて火花を散らし、打たれた駒から明るい波紋が広がる


func _init() -> void:
	hit = .36
	total = .76
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), motif("hammer")]


func open() -> void:
	var hang := near(0, 86)
	var shoe := actor(80.0, hang, {"source": from, "hue": fire()})
	(
		shoe
		. form(0.10)
		. at(0.18)
		. by(Vector2(0, 5), 0.03)
		. by(Vector2(0, -5), 0.06)
		. at(0.36)
		. by(Vector2(0, 9), 0.03)
		. by(Vector2(0, -9), 0.08)
		. at(0.48)
		. crumble(0.26, Vector2.ZERO, 90.0)
	)
	var hammer := actor(
		84.0,
		hang + Vector2(74, 6) * zoom,
		{"shape": forms()[1], "source": from, "pivot": Vector2(0.44, 0.46), "turn": 0.9}
	)
	(
		hammer
		. form(0.10)
		. at(0.10)
		. turn(-0.30, 0.08, SandActor.IN)
		. turn(0.95, 0.10, SandActor.OUT)
		. turn(-0.36, 0.08, SandActor.IN)
		. turn(-0.1, 0.10)
		. crumble(0.24, Vector2.ZERO, 80.0)
	)
	for i in 2:
		puff(
			hang + Vector2(0, -28) * zoom,
			0.18 + 0.18 * i,
			40 + 30 * i,
			Vector2(0, -160),
			{
				"hue": [Color.WHITE, UiPalette.FUSE_SPARK, colors[0]],
				"wild": Vector2(520, 220),
				"size": 3.2,
				"life": 0.4
			}
		)
