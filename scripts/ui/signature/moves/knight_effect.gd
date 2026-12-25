extends SandPlay
## ナイトの効果(GameDesign.md 9章): 攻撃で相手を砕くたび、駒から砂の騎馬の頭が跳び出して、
## 桂馬のように一度高く跳ねてから自分の体力の溝へ降り、明るい波紋が広がる


func _init() -> void:
	hit = .42
	total = .64


func open() -> void:
	var way := side_of(0)
	var horse := actor(
		88.0, near(0, 30), {"source": from, "flip": way < 0.0, "pivot": Vector2(0, 0.3)}
	)
	horse.form(0.10).at(0.08).by(Vector2(way * 20.0, -50), 0.10, SandActor.OUT).meanwhile().turn(
		-way * 0.3, 0.10
	)
	(
		horse
		. at(0.20)
		. fly(targets[0], 0.22, SandActor.IN, 30.0)
		. meanwhile()
		. turn(way * 0.3, 0.22)
		. crumble(0.12)
	)
	tail(horse, 0.08, 0.34, 170, {"area": Vector2(18, 14), "size": 3.6})
