extends SandPlay
## バケツの効果(GameDesign.md 9章): 設置で、駒の頭上から砂の桶が弧を描いて相手の駒へ振り下ろされ、
## ひと汲みするとくすんだ波紋が縮み、砂を満たした桶が戻って駒の頭上で崩れる


func _init() -> void:
	hit = .44
	total = .92
	up = 120.0


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 88)
	var pail := actor(92.0, hang, {"source": from, "flip": way < 0.0, "pivot": Vector2(0, -0.2)})
	(
		pail
		. form(0.14)
		. at(0.12)
		. turn(-way * 0.5, 0.08)
		. at(0.20)
		. fly(over(0, 10), 0.22, SandActor.IN, -30.0)
		. meanwhile()
		. turn(way * 1.0, 0.24)
	)
	(
		pail
		. at(0.44)
		. turn(way * 0.1, 0.12, SandActor.OUT)
		. at(0.48)
		. fly(hang, 0.28, SandActor.SOFT, 70.0)
		. at(0.76)
		. size(Vector2(1.08, 0.92), 0.04)
		. crumble(0.12, Vector2.ZERO, 90.0)
	)
	puff(
		over(0, 0),
		0.42,
		70,
		Vector2(0, -180),
		{"area": Vector2(40, 20), "wild": Vector2(180, 130), "size": 3.8}
	)
	flow(
		over(0, 0),
		hang,
		0.46,
		0.32,
		160,
		70.0,
		{"area": Vector2(30, 30), "spread": Vector2(12, 6), "lag": 0.3, "size": 3.8}
	)
	tail(pail, 0.48, 0.28, 70, {"area": Vector2(20, 8), "fall": 0.8})
	jet(
		hang,
		0.80,
		0.08,
		60,
		Vector2(0, 200),
		{"area": Vector2(18, 6), "wild": Vector2(50, 60), "floor": foot.y + 4.0}
	)
