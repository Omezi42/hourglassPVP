extends SandPlay
## グロウの効果(GameDesign.md 9章): 反転で、駒の内側から砂の日輪がふくらんで昇り、
## 光の筋を回しながら脈打って、明るい砂粒が駒の周りを1周してから明るい波紋が広がる


func _init() -> void:
	hit = .58
	total = .90
	up = 150.0


func open() -> void:
	var sun := actor(104.0, near(0, 10), {"source": near(0, -40)})
	sun.grow(0.3, 0.0).form(0.18).at(0.04).fly(near(0, 96), 0.28, SandActor.OUT).meanwhile().grow(
		1.0, 0.28, SandActor.OVER
	)
	sun.at(0.0).spin(2.4, 0.8).at(0.40).grow(1.22, 0.10).grow(0.9, 0.10).at(0.60).crumble(
		0.26, Vector2.ZERO, 70.0
	)
	var orbit := whirl(200, foot, 5.0, Vector2(70, 78), 3.2)
	(
		orbit
		. at(0.18)
		. form(0.12)
		. at(0.24)
		. by(Vector2(0, -96), 0.34)
		. meanwhile()
		. grow(0.7, 0.34)
		. at(0.52)
		. crumble(0.14)
	)
