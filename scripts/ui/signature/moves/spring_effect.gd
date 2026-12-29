extends SandPlay
## スプリングの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の花が開いて回り、花びらが1枚ずつ離れて
## 対象へ舞い、最後の1枚が届いたところで明るい波紋が広がる


func _init() -> void:
	hit = .52
	total = .84
	up = 142.0


func forms() -> Array:
	return [SandShape.of(card), motif("moss", SandShape.COARSE)]


func open() -> void:
	var hang := near(0, 90)
	var flower := actor(94.0, hang, {"source": from})
	(
		flower
		. grow(0.3, 0.0)
		. form(0.14)
		. meanwhile()
		. grow(1.0, 0.20, SandActor.OVER)
		. at(0.08)
		. turn(1.4, 0.44)
		. at(0.44)
		. crumble(0.34, Vector2.ZERO, 60.0)
	)
	for i in 5:
		var angle := TAU * i / 5.0 - PI * 0.5
		var leave := 0.12 + 0.03 * i
		var travel := hit - leave - 0.12 + 0.03 * i
		var petal := actor(
			21.0,
			hang + Vector2.from_angle(angle) * 34.0 * zoom,
			{"shape": forms()[1], "turn": angle}
		)
		petal.at(leave).form(0.05).at(leave).fly(
			over(0, 34 - 14 * i, -24 + 12 * i), travel, SandActor.SOFT, 26.0 + 9.0 * i
		)
		petal.meanwhile().spin(5.0, travel).crumble(0.08, Vector2.ZERO, 20.0)
		tail(petal, leave, travel, 26, {"size": 2.6})
