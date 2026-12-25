extends SandPlay
## マスクの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の仮面が現れて相手の駒へ飛んで顔に重なり、
## 駒の砂を写し取ってくすんだ波紋が縮み、写した砂が駒へ流れ込む


func _init() -> void:
	hit = .66
	total = .88
	up = 104.0


func open() -> void:
	var face := actor(96.0, near(0, 84), {"source": from})
	(
		face
		. form(0.14)
		. at(0.14)
		. turn(-0.14, 0.08)
		. turn(0.0, 0.06)
		. at(0.24)
		. fly(over(0, 14), 0.20, SandActor.SOFT, 40.0)
		. at(0.44)
		. size(Vector2(1.1, 0.92), 0.04)
		. size(Vector2.ONE, 0.08)
		. at(0.64)
		. crumble(0.22, Vector2.ZERO, 50.0)
	)
	tail(face, 0.24, 0.20, 90)
	flow(
		over(0, 0),
		from,
		0.48,
		0.34,
		260,
		50.0,
		{"area": Vector2(38, 44), "spread": Vector2(24, 30), "lag": 0.45, "size": 3.8}
	)
