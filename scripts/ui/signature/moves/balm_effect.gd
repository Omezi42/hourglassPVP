extends SandPlay
## バームの効果(GameDesign.md 9章): 被弾で、駒の頭上に砂の薬瓶が現れてふたが跳ね、
## 瓶が傾いて薬の砂を自分の体力の溝へとろりと注ぎ、明るい波紋が広がる


func _init() -> void:
	hit = .72
	total = 1.04
	up = 160.0


func forms() -> Array:
	return [
		SandForms.part(card, "cap", func(at: Vector2) -> bool: return at.y < -0.3),
		SandForms.part(card, "jar", func(at: Vector2) -> bool: return at.y >= -0.3)
	]


func open() -> void:
	var hang := near(0, 96)
	var lean := 2.0 * side_of(0)
	var jar := actor(104.0, hang, {"shape": forms()[1], "source": from})
	jar.form(0.20).at(0.28).turn(lean, 0.16, SandActor.OVER).at(0.70).crumble(
		0.28, Vector2.ZERO, 60.0
	)
	var cap := actor(104.0, hang, {"shape": forms()[0], "source": from})
	(
		cap
		. form(0.20)
		. at(0.20)
		. by(Vector2(lean * -26.0, -20), 0.20, SandActor.OUT, 30.0)
		. meanwhile()
		. spin(-lean * 2.0, 0.24)
		. crumble(0.12, Vector2.ZERO, 40.0)
	)
	var mouth := hang + Vector2.UP.rotated(lean) * 34.0 * zoom
	flow(
		mouth,
		targets[0],
		0.38,
		0.34,
		220,
		24.0,
		{"area": Vector2(4, 4), "spread": Vector2(34, 5), "size": 3.6, "lag": 0.55}
	)
	glow_at(0.72, base(0), 96.0)
