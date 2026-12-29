extends SandPlay
## サンライズの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の地平が引かれて朝日がせり上がり、
## 光の筋を回しながら、くすんだ砂を相手の体力の溝へ流して、くすんだ波紋が縮む


func _init() -> void:
	hit = .56
	total = .78
	up = 150.0


func forms() -> Array:
	return [motif("glow")]


func open() -> void:
	var level := near(0, 70)
	line(
		span(level + Vector2(-70, 0) * zoom, level + Vector2(70, 0) * zoom),
		0.02,
		0.12,
		0.42,
		90,
		{"area": Vector2(2, 2), "size": 3.4}
	)
	var sun := actor(100.0, level, {"shape": forms()[0], "source": level, "hue": fire()})
	(
		sun
		. size(Vector2(0.7, 0.3), 0.0)
		. at(0.08)
		. form(0.12)
		. meanwhile()
		. size(Vector2.ONE, 0.24, SandActor.OUT)
		. meanwhile()
		. by(Vector2(0, -34), 0.28, SandActor.OUT)
		. at(0.10)
		. turn(0.9, 0.46)
		. at(0.54)
		. crumble(0.24, Vector2.ZERO, 70.0)
	)
	flow(
		level + Vector2(0, -34) * zoom,
		targets[0],
		0.24,
		0.32,
		200,
		20.0,
		{
			"hue": [colors[1], colors[2]],
			"area": Vector2(24, 24),
			"spread": Vector2(30, 5),
			"lag": 0.4,
			"size": 4.0
		}
	)
