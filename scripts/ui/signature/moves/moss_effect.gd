extends SandPlay
## モスの効果(GameDesign.md 9章): 味方が砕けるたび、駒の足元から砂の蔓が這い上がって葉が左右に2枚開
## き、開ききったところで明るい波紋が広がる


func _init() -> void:
	hit = .60
	total = .92


func open() -> void:
	for way: float in [-1.0, 1.0]:
		var stem := func(k: float) -> Vector2:
			return foot + Vector2(way * (62.0 - 12.0 * sin(k * PI * 2.0)), -118.0 * k) * zoom
		line(
			stem, 0.02 if way < 0.0 else 0.10, 0.30, 0.34, 100, {"area": Vector2(3, 3), "size": 3.2}
		)
		var at: Vector2 = stem.call(0.62 if way < 0.0 else 0.95)
		var leaf := actor(
			50.0,
			at,
			{"source": at, "pivot": Vector2(-0.4, 0.4), "flip": way < 0.0, "turn": way * 0.7}
		)
		(
			leaf
			. size(Vector2(0.1, 0.1), 0.0)
			. at(0.28 if way < 0.0 else 0.38)
			. form(0.08)
			. meanwhile()
			. size(Vector2.ONE, 0.18, SandActor.OVER)
			. at(0.68)
			. crumble(0.24, Vector2.ZERO, 40.0)
		)
