extends SandPlay
## ラストアワーの効果(GameDesign.md 9章): 1点ごとに、駒の頭上で砂の鐘が大きく振れて鳴り、
## 鐘の口から音の輪が1つ放たれて対象へ飛び、打ち当たる


func _init() -> void:
	hit = .48
	total = .70
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.hoop(0.08)]


func open() -> void:
	var way := side_of(0)
	var bell := actor(98.0, near(0, 134), {"source": from, "pivot": Vector2(0, -0.46)})
	(
		bell
		. form(0.12)
		. at(0.08)
		. turn(-0.55 * way, 0.10, SandActor.OUT)
		. turn(0.6 * way, 0.10, SandActor.IN)
		. turn(-0.3 * way, 0.14)
		. turn(0.0, 0.10)
		. at(0.48)
		. crumble(0.22, Vector2.ZERO, 80.0)
	)
	var mouth := near(way * 30.0, 58)
	puff(mouth, 0.27, 24, Vector2(way * 100.0, 20), {"wild": Vector2(160, 120), "life": 0.26})
	var wave := actor(92.0, mouth, {"shape": forms()[1]})
	(
		wave
		. grow(0.3, 0.0)
		. at(0.26)
		. form(0.04)
		. meanwhile()
		. fly(over(0, 0), 0.22, SandActor.IN)
		. meanwhile()
		. grow(1.0, 0.22)
		. size(Vector2(0.5, 0.5), 0.05)
		. meanwhile()
		. crumble(0.06, Vector2.ZERO, 0.0)
	)
	tail(wave, 0.26, 0.22, 60, {"area": Vector2(24, 24)})
