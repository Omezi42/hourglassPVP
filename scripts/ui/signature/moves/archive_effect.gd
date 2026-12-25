extends SandPlay
## アーカイブの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の本が3冊並び、まん中の1冊が抜き取られ
## てひらりと開き、自分の手札へ飛んでいく


func _init() -> void:
	hit = .62
	total = .84
	up = 150.0


func forms() -> Array:
	return [
		SandForms.part(card, "left", func(at: Vector2) -> bool: return at.x < -0.225),
		SandForms.part(
			card, "middle", func(at: Vector2) -> bool: return at.x >= -0.225 and at.x < 0.05
		),
		SandForms.part(card, "right", func(at: Vector2) -> bool: return at.x >= 0.05)
	]


func open() -> void:
	var hang := near(0, 90)
	for i in 3:
		var book := actor(100.0, hang, {"shape": forms()[i], "source": from})
		book.at(0.03 * i).form(0.14)
		if i != 1:
			book.at(0.30).by(Vector2(12 if i == 0 else -12, 0), 0.10).at(0.50).crumble(
				0.30, Vector2.ZERO, 70.0
			)
			continue
		book.at(0.18).by(Vector2(0, -34), 0.12, SandActor.OVER).at(0.34).fly(
			hand(), 0.28, SandActor.SOFT, 60.0
		)
		book.at(0.34).flap(2, 0.28, 0.3).at(0.60).crumble(0.10, Vector2.ZERO, 0.0)
		tail(book, 0.34, 0.28, 110, {"area": Vector2(12, 20)})
