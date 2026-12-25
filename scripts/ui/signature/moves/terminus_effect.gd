extends SandPlay
## テルミヌスの効果(GameDesign.md 9章): 設置で山札が0枚のとき、駒の脇に砂のレールが2本伸びて、
## 奥から砂の列車が大きくなりながら走ってきて、砂煙を上げて手前で止まる


func _init() -> void:
	hit = .54
	total = .76


func open() -> void:
	var far := near(118, 96)
	var near_by := foot + Vector2(118, 34) * zoom
	for way: float in [-1.0, 1.0]:
		line(
			span(far + Vector2(way * 8.0, 0) * zoom, near_by + Vector2(way * 44.0, 0) * zoom),
			0.02,
			0.18,
			0.44,
			120,
			{"hue": hues(UiPalette.STEEL), "area": Vector2(2, 2), "size": 3.0}
		)
	for i in 5:
		var k := (i + 1) / 6.0
		var tie := far.lerp(near_by, k * k)
		var half := lerpf(12.0, 54.0, k * k) * zoom
		line(
			span(tie - Vector2(half, 0), tie + Vector2(half, 0)),
			0.04 + 0.03 * i,
			0.06,
			0.44,
			40,
			{"hue": hues(UiPalette.OAK), "area": Vector2(1, 2), "size": 3.0}
		)
	var train := actor(120.0, far, {"source": far, "pivot": Vector2(0, 0.46)})
	(
		train
		. grow(0.2, 0.0)
		. at(0.12)
		. form(0.10)
		. at(0.16)
		. fly(near_by, 0.34, SandActor.IN)
		. meanwhile()
		. grow(1.0, 0.34, SandActor.IN)
		. at(0.50)
		. size(Vector2(1.06, 0.94), 0.04)
		. size(Vector2.ONE, 0.06)
		. at(0.60)
		. crumble(0.16, Vector2.ZERO, 60.0)
	)
	puff(
		near_by,
		0.50,
		90,
		Vector2(0, -70),
		{
			"hue": dust(foot),
			"area": Vector2(50, 4),
			"wild": Vector2(320, 90),
			"size": 4.4,
			"life": 0.45,
			"floor": near_by.y + 6.0
		}
	)
