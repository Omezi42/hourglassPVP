extends SandPlay
## 目覚めの砂(GameDesign.md 9章): 空いたくぼみへ砂が渦を巻いて集まり、砂時計の形が下から立ち上がって
## 、固まったところで駒が現れる


func _init() -> void:
	hit = .74
	total = .96


func forms() -> Array:
	return [motif("sand")]


func open() -> void:
	glow_at(0.04, base(0), 120.0, true)
	trace(
		round_path(base(0), Vector2(100, 34), 0.0, 2.0),
		0.0,
		0.46,
		220,
		Vector2(0, -40),
		{"wild": Vector2(50, 30), "life": 0.3}
	)
	flow(from, base(0), 0.0, 0.26, 130, 40.0, {"spread": Vector2(80, 10)})
	var eddy := whirl(420, base(0), 150.0, Vector2(70, 34), 3.0)
	(
		eddy
		. size(Vector2(1.0, 0.2), 0.0)
		. form(0.22)
		. meanwhile()
		. size(Vector2.ONE, 0.36, SandActor.OUT)
		. at(0.42)
		. size(Vector2(0.5, 1.0), 0.22)
		. at(0.58)
		. crumble(0.18)
	)
	var body := actor(
		158.0, base(0), {"shape": forms()[0], "source": base(0), "pivot": Vector2(0, 0.5)}
	)
	(
		body
		. size(Vector2(0.8, 0.1), 0.0)
		. at(0.32)
		. form(0.30)
		. meanwhile()
		. size(Vector2.ONE, 0.38, SandActor.OUT)
		. at(0.74)
		. crumble(0.18, Vector2.ZERO, 60.0)
	)
