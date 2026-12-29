extends SandPlay
## パイクの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の長い矛が現れて回り、対象の脇へ斜めに飛んで
## 砂へ突き立ち、柄が震えたところで明るい波紋が広がる


func _init() -> void:
	hit = .56
	total = .88
	up = 150.0


func open() -> void:
	var way := side_of(0)
	var plant := base(0, -way * 52.0)
	var pike := actor(150.0, near(0, 100), {"source": from, "turn": PI * 0.25})
	pike.form(0.20).meanwhile().turn(-PI * 0.25 - way * 0.2, 0.28, SandActor.OVER)
	pike.at(0.28).by(Vector2(-way * 14.0, -26), 0.08, SandActor.OUT)
	pike.fly(plant + Vector2(0, -58) * zoom, 0.20, SandActor.IN, 20.0).sway(0.09, 3.0, 0.20)
	pike.at(0.72).crumble(0.16, Vector2.ZERO, 90.0)
	tail(pike, 0.36, 0.20, 80)
	puff(
		plant,
		0.56,
		50,
		Vector2(0, -210),
		{
			"hue": dust(plant),
			"area": Vector2(10, 3),
			"wild": Vector2(240, 110),
			"floor": plant.y + 5.0
		}
	)
	ripple(plant, 70.0, 0.56)
