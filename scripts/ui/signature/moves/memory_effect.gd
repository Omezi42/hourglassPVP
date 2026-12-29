extends SandPlay
## メモリーの効果(GameDesign.md 9章): 落砂で、駒の頭上に砂の泡が浮かび、中で1冊の本がゆらめいて札に
## 変わり、泡がはじけて札が自分の山札へ飛ぶ


func _init() -> void:
	hit = .74
	total = .96
	up = 160.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.05), SandForms.slip()]


func open() -> void:
	var hang := near(0, 92)
	var bubble := actor(118.0, near(0, 40), {"shape": forms()[1], "source": from})
	bubble.grow(0.2, 0.0).form(0.16).meanwhile().fly(hang, 0.26, SandActor.OUT).meanwhile().grow(
		1.0, 0.26, SandActor.OVER
	)
	(
		bubble
		. at(0.24)
		. size(Vector2(1.06, 0.95), 0.10)
		. size(Vector2(0.97, 1.04), 0.10)
		. size(Vector2.ONE, 0.05)
		. crumble(0.12, Vector2.ZERO, 0.0)
	)
	var book := actor(56.0, near(0, 40), {"source": from})
	(
		book
		. at(0.06)
		. form(0.20)
		. at(0.0)
		. fly(hang, 0.26, SandActor.OUT)
		. sway(0.14, 1.0, 0.20)
		. at(0.44)
		. crumble(0.10, Vector2.ZERO, 0.0)
	)
	puff(
		hang,
		0.48,
		44,
		Vector2(0, 20),
		{"area": Vector2(44, 44), "wild": Vector2(160, 160), "fall": 0.3}
	)
	deal(hang, 0.50, 0.24)
