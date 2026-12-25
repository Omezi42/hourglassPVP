extends SandPlay
## 籠手(GameDesign.md 9章): 離した位置から砂の握り拳が味方の駒の頭上へ飛び、振りかぶって駒へ打ち下ろ
## されると、力が入るように足元の砂が輪になって跳ねる


func _init() -> void:
	hit = .42
	total = .64


func open() -> void:
	var raised := crest(0, 100) + Vector2(0, 16) * zoom
	var fist := actor(100.0, from)
	(
		fist
		. form(0.12)
		. at(0.10)
		. fly(raised, 0.16, SandActor.SOFT, 20.0)
		. at(0.28)
		. by(Vector2(0, -16), 0.06, SandActor.OUT)
		. at(0.35)
		. fly(over(0, 16), 0.07, SandActor.IN)
		. size(Vector2(1.14, 0.86), 0.03)
		. size(Vector2.ONE, 0.05)
		. at(0.50)
		. crumble(0.14, Vector2.ZERO, 50.0)
	)
	tail(fist, 0.10, 0.16, 80)
	trace(
		round_path(base(0), Vector2(62, 20)),
		0.41,
		0.05,
		110,
		Vector2(0, -190),
		{
			"area": Vector2(6, 4),
			"wild": Vector2(120, 80),
			"floor": base(0).y + 5.0,
			"size": 3.8,
			"life": 0.4
		}
	)
