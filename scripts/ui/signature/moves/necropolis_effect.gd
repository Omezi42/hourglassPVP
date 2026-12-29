extends SandPlay
## ネクロポリスの効果(GameDesign.md 9章): 設置で、空いたくぼみそれぞれから砂の墓石がせり上がって震え
## 、ひびから砂が噴き出して駒が現れる


func _init() -> void:
	hit = .52
	total = .74


func sound() -> int:
	return SoundBank.Sfx.SIG_NECROPOLIS


func forms() -> Array:
	return [motif("burial")]


func open() -> void:
	for i in targets.size():
		var late := 0.03 * i
		var stone := actor(
			124.0, base(i), {"shape": forms()[0], "source": base(i), "pivot": Vector2(0, 0.5)}
		)
		(
			stone
			. size(Vector2(1.0, 0.05), 0.0)
			. at(late)
			. form(0.12)
			. meanwhile()
			. size(Vector2.ONE, 0.22, SandActor.OUT)
			. at(0.30)
			. shake(Vector2(4, 0), 6.0, 0.20)
			. at(0.50)
			. crumble(0.24, Vector2.ZERO, 90.0)
		)
		jet(
			base(i),
			late,
			0.22,
			60,
			Vector2(0, -90),
			{
				"hue": dust(base(i)),
				"area": Vector2(40, 4),
				"wild": Vector2(130, 60),
				"floor": base(i).y + 5.0
			}
		)
		line(
			jagged(over(i, 30), over(i, -60), 10.0, 5),
			0.30,
			0.12,
			0.10,
			46,
			{"hue": [Color.WHITE, colors[0]], "size": 2.8}
		)
		jet(
			over(i, -20),
			0.40,
			0.14,
			90,
			Vector2(0, -260),
			{
				"area": Vector2(8, 26),
				"wild": Vector2(260, 100),
				"floor": base(i).y + 5.0,
				"size": 3.8
			}
		)
