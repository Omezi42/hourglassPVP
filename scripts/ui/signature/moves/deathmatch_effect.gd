extends SandPlay
## デスマッチ(GameDesign.md 9章): 相手の駒の両脇と手前から砂の柵が次々に突き出して囲い、
## 中で砂の刀が左右から打ち合って砂がはじける


func _init() -> void:
	hit = .54
	total = .76


func forms() -> Array:
	return [SandShape.of(card), motif("duelist")]


func open() -> void:
	for i in targets.size():
		for side in 3:
			var aside := [-92.0, 92.0, 0.0][side] as float
			var spot := base(i, aside) + Vector2(0, 26.0 if side == 2 else 4.0) * zoom
			var fence := actor(
				76.0 if side < 2 else 60.0, spot, {"source": spot, "pivot": Vector2(0, 0.46)}
			)
			(
				fence
				. size(Vector2(1.0, 0.1), 0.0)
				. at(0.06 + 0.08 * side)
				. form(0.08)
				. meanwhile()
				. size(Vector2.ONE, 0.12, SandActor.OVER)
				. at(0.56 + 0.02 * side)
				. crumble(0.16, Vector2.ZERO, 70.0)
			)
			puff(
				spot,
				0.08 + 0.08 * side,
				20,
				Vector2(0, -140),
				{
					"hue": dust(spot),
					"area": Vector2(26, 4),
					"wild": Vector2(120, 60),
					"floor": spot.y + 5.0,
					"size": 3.8
				}
			)
		for way: float in [-1.0, 1.0]:
			var blade := actor(
				98.0,
				over(i, -46, way * 50.0),
				{
					"shape": forms()[1],
					"source": from,
					"flip": way > 0.0,
					"pivot": Vector2(-0.42, 0.44),
					"hue": hues(UiPalette.STEEL),
					"turn": way * 0.7
				}
			)
			(
				blade
				. at(0.24)
				. form(0.12)
				. meanwhile()
				. turn(way * 1.4, 0.16, SandActor.OUT)
				. at(0.44)
				. turn(-way * 0.35, 0.10, SandActor.IN)
				. shake(Vector2(5, 0), 3.0, 0.08)
				. at(0.62)
				. crumble(0.12, Vector2(way * 40.0, 0), 60.0)
			)
