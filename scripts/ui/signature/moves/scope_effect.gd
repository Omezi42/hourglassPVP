extends SandPlay
## スコープの効果(GameDesign.md 9章): 設置で、駒の頭上に砂の望遠鏡が立って山札の方へ筒を向け、
## 覗いた先まで光の筋が伸びて、山札の上に砂の札が1枚浮かんで光る


func _init() -> void:
	hit = .66
	total = .88
	up = 120.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.slip()]


func open() -> void:
	var way := signf(deck().x - from.x)
	var tube := actor(
		104.0, near(0, 44), {"source": from, "flip": way > 0.0, "pivot": Vector2(0, 0.42)}
	)
	(
		tube
		. form(0.16)
		. at(0.14)
		. turn(-way * 0.16, 0.12)
		. turn(way * 0.12, 0.16, SandActor.SOFT)
		. at(0.66)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	var lens := near(way * 44.0, 128)
	var spot := deck() + Vector2(0, -40) * zoom
	line(span(lens, spot, -30.0), 0.38, 0.16, 0.22, 150, {"area": Vector2(2, 2), "size": 3.0})
	var slip := actor(62.0, spot, {"shape": forms()[1], "source": deck()})
	slip.at(0.46).form(0.16).meanwhile().by(Vector2(0, -8), 0.18, SandActor.OUT).at(0.72).crumble(
		0.16, Vector2.ZERO, 40.0
	)
