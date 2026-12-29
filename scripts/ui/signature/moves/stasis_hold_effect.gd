extends SandPlay
## スタシスの効果(GameDesign.md 9章): 設置で、砂の一時停止の印が相手の駒の頭上へ飛んで胸へ押しつけら
## れ、駒のまわりを回っていた砂の輪がその場でぴたりと止まって浮かぶ


func _init() -> void:
	hit = .58
	total = .80


func open() -> void:
	var badge := actor(92.0, near(0, 60), {"source": from})
	(
		badge
		. form(0.14)
		. at(0.12)
		. fly(over(0, 26), 0.24, SandActor.SOFT, 20.0)
		. meanwhile()
		. grow(1.2, 0.24)
		. at(0.46)
		. fly(over(0, 0), 0.12, SandActor.IN)
		. meanwhile()
		. grow(1.0, 0.12)
		. size(Vector2(1.14, 0.88), 0.03)
		. size(Vector2.ONE, 0.07)
		. at(0.66)
		. crumble(0.14, Vector2.ZERO, 0.0)
	)
	tail(badge, 0.12, 0.24, 80)
	trace(
		round_path(over(0, -10), Vector2(74, 24), 0.0, 2.0),
		0.18,
		0.40,
		190,
		Vector2.ZERO,
		{"area": Vector2(3, 3), "wild": Vector2(16, 16), "fall": 0.0, "life": 0.18}
	)
	line(
		round_path(over(0, -10), Vector2(74, 24), 0.0, 1.0),
		0.56,
		0.02,
		0.20,
		90,
		{"wild": Vector2.ZERO, "size": 3.6}
	)
