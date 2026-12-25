extends SandPlay
## シールの効果(GameDesign.md 9章): 設置で、砂の封書が駒から相手の駒へ滑るように飛び、
## 頭上から赤い蝋の印が落ちて封書ごと駒へ押しつけられ、くすんだ波紋が縮む


func _init() -> void:
	hit = .56
	total = .78
	up = 90.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var wax := hues(UiPalette.SEAL_WAX)
	var letter := actor(96.0, near(0, 70), {"source": from})
	(
		letter
		. form(0.14)
		. at(0.12)
		. fly(over(0, 0), 0.24, SandActor.SOFT, 40.0)
		. meanwhile()
		. turn(side_of(0) * 0.2, 0.12)
		. turn(0.0, 0.12)
		. at(0.58)
		. size(Vector2(1.05, 0.95), 0.04)
		. at(0.64)
		. crumble(0.14, Vector2.ZERO, 60.0)
	)
	tail(letter, 0.12, 0.24, 90)
	var stamp := actor(40.0, over(0, 56), {"shape": forms()[1], "hue": wax})
	(
		stamp
		. at(0.30)
		. form(0.10)
		. at(0.46)
		. fly(over(0, 0), 0.10, SandActor.IN)
		. size(Vector2(1.3, 1.1), 0.04)
		. at(0.66)
		. crumble(0.12, Vector2.ZERO, 60.0)
	)
	puff(
		over(0, 0), 0.56, 50, Vector2(0, -30), {"hue": wax, "wild": Vector2(280, 200), "size": 3.4}
	)
