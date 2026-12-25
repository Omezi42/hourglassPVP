extends SandPlay
## バーブの効果(GameDesign.md 9章): 被弾で、駒から砂の釣り針が鎖の尾を引いて対象へ投げつけられ、
## 引っかかったところでぐいと引かれて刺さる


func _init() -> void:
	hit = .40
	total = .62


func open() -> void:
	var way := side_of(0)
	var hook := actor(74.0, near(way * 20.0, 30), {"source": from, "flip": way < 0.0})
	var grip := over(0, 8)
	hook.form(0.14).meanwhile().by(Vector2(way * -20.0, 26), 0.14, SandActor.OUT).at(0.14).fly(
		grip, 0.20, SandActor.IN, 46.0
	)
	(
		hook
		. at(0.02)
		. spin(way * -5.6, 0.32)
		. at(0.34)
		. turn(way * -6.0, 0.06)
		. at(0.40)
		. by(Vector2(way * -26.0, 8), 0.10, SandActor.OUT)
		. crumble(0.12, Vector2.ZERO, 50.0)
	)
	line(
		span(near(way * 24.0, 14), grip, -44.0),
		0.16,
		0.19,
		0.26,
		170,
		{"size": 3.4, "area": Vector2(2, 3)}
	)
