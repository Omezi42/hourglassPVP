extends SandPlay
## ホイールの効果(GameDesign.md 9章): 反転で、駒の頭上に砂の歯車が現れて砂を散らしながら空回りし、
## 転がり出て相手の体力の溝へ体当たりする


func _init() -> void:
	hit = .60
	total = .82
	up = 140.0


func open() -> void:
	var way := side_of(0)
	var hang := near(0, 90)
	var wheel := actor(92.0, hang, {"source": from})
	wheel.form(0.18).at(0.0).spin(way * 9.0, 0.34, SandActor.IN).spin(way * 8.0, 0.30)
	wheel.at(0.26).by(Vector2(-way * 18.0, 0), 0.08, SandActor.OUT).fly(
		targets[0], 0.26, SandActor.IN, 44.0
	)
	wheel.at(0.60).by(Vector2(-way * 22.0, 34), 0.18, SandActor.OUT).meanwhile().crumble(
		0.18, Vector2(-way * 40.0, 0), 50.0
	)
	var sparks := {"area": Vector2(6, 4), "wild": Vector2(90, 90), "size": 3.2, "life": 0.36}
	jet(hang + Vector2(-way * 30.0, 34) * zoom, 0.12, 0.22, 90, Vector2(-way * 330.0, 60), sparks)
	tail(wheel, 0.34, 0.26, 130, {"area": Vector2(24, 24), "size": 3.4})
