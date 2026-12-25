extends SandPlay
## グラディエイターの効果(GameDesign.md 9章): 攻撃するたび、駒の頭上に砂の闘技場がせり上がり、
## 足元の砂が扇のように舞い上がって、闘技場が沈むと明るい波紋が広がる


func _init() -> void:
	hit = .38
	total = .60
	up = 86.0


func open() -> void:
	var arena := actor(116.0, near(0, 42), {"source": from, "pivot": Vector2(0, 0.46)})
	(
		arena
		. size(Vector2(1.0, 0.2), 0.0)
		. form(0.10)
		. meanwhile()
		. size(Vector2(1.0, 1.08), 0.14, SandActor.OUT)
		. size(Vector2.ONE, 0.06)
		. at(0.36)
		. size(Vector2(1.04, 0.4), 0.14, SandActor.IN)
		. meanwhile()
		. crumble(0.20, Vector2.ZERO, 60.0)
	)
	for i in 5:
		var lean := lerpf(-1.0, 1.0, i / 4.0)
		jet(
			foot + Vector2(lean * 40.0, 0) * zoom,
			0.16,
			0.16,
			44,
			Vector2(lean * 260.0, -330.0 + 90.0 * absf(lean)),
			{
				"hue": dust(foot),
				"area": Vector2(8, 4),
				"wild": Vector2(40, 60),
				"floor": foot.y + 5.0,
				"size": 4.0,
				"life": 0.45
			}
		)
