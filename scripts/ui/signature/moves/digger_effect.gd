extends SandPlay
## ディガーの効果(GameDesign.md 9章): 設置で、駒の足元の脇に砂のつるはしが2度打ち下ろされて土くれが
## 跳ね、2度目で砂の札が1枚掘り出されて自分の手札へ飛ぶ


func _init() -> void:
	hit = .74
	total = .96


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var pit := foot + Vector2(88, 4) * zoom
	var pick := actor(
		116.0, pit + Vector2(46, -30) * zoom, {"source": foot, "pivot": Vector2(-0.38, 0.38)}
	)
	pick.form(0.14)
	for i in 2:
		var beat := 0.28 + 0.20 * i
		(
			pick
			. at(beat - 0.14)
			. turn(0.5, 0.09, SandActor.OUT)
			. turn(-0.75, 0.05, SandActor.IN)
			. at(beat + 0.02)
			. turn(-0.55, 0.05)
		)
		puff(
			pit,
			beat,
			46 + 24 * i,
			Vector2(-40, -280),
			{
				"hue": dust(foot),
				"area": Vector2(12, 4),
				"wild": Vector2(220, 130),
				"floor": pit.y + 5.0,
				"size": 4.2,
				"life": 0.5
			}
		)
		ripple(pit, 60.0 + 20.0 * i, beat)
	pick.at(0.60).crumble(0.24, Vector2.ZERO, 60.0)
	var found := deal(pit + Vector2(-6, -20) * zoom, 0.54, 0.20, hand())
