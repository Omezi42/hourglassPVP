extends SandPlay
## クラックの効果(GameDesign.md 9章): 被弾で、駒の頭上に砂の卵が現れてひびから上下に割れ、
## 中から砂の札が1枚跳ね出て自分の山札へ飛ぶ


func _init() -> void:
	hit = .64
	total = .86
	up = 150.0


func forms() -> Array:
	return [
		SandForms.part(card, "top", func(at: Vector2) -> bool: return at.y < -0.02),
		SandForms.part(card, "low", func(at: Vector2) -> bool: return at.y >= -0.02),
		SandForms.slip()
	]


func open() -> void:
	var nest := near(0, 88)
	var cap := actor(104.0, nest, {"shape": forms()[0], "source": from})
	var cup := actor(104.0, nest, {"shape": forms()[1], "source": from})
	for each: SandActor in [cap, cup]:
		each.form(0.18).at(0.18).sway(0.16, 2.0, 0.14)
	(
		cap
		. at(0.32)
		. by(Vector2(26, -40), 0.14, SandActor.OUT)
		. meanwhile()
		. turn(0.9, 0.18)
		. at(0.44)
		. crumble(0.22, Vector2(20, 0), 90.0)
	)
	cup.at(0.46).crumble(0.26, Vector2.ZERO, 90.0)
	puff(nest, 0.32, 60, Vector2(0, -160), {"area": Vector2(30, 4), "wild": Vector2(260, 160)})
	deal(nest, 0.38, 0.26)
