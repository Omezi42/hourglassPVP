extends SandPlay
## ホイッスルの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の笛が現れて鋭く震え、
## 音の輪が3つ続けて相手の駒へ飛び、届くと砂がはじける


func _init() -> void:
	hit = .60
	total = .82
	up = 110.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.08)]


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 86)
	var pipe := actor(88.0, hang, {"source": from, "flip": way < 0.0})
	pipe.form(0.14)
	for i in 3:
		var leave := 0.16 + 0.10 * i
		pipe.at(leave).shake(Vector2(4, 3), 4.0, 0.08)
		var wave := actor(
			56.0 + 12.0 * i, hang + Vector2(way * 20.0, -30) * zoom, {"shape": forms()[1]}
		)
		(
			wave
			. grow(0.3, 0.0)
			. at(leave)
			. form(0.03)
			. meanwhile()
			. fly(over(0, 0), 0.24, SandActor.IN)
			. meanwhile()
			. grow(1.0, 0.24)
			. crumble(0.06, Vector2.ZERO, 0.0)
		)
		tail(wave, leave, 0.24, 40, {"area": Vector2(20, 20)})
	pipe.at(0.52).crumble(0.26, Vector2.ZERO, 80.0)
