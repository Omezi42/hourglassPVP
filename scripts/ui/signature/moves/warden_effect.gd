extends SandPlay
## ウォーデンの効果(GameDesign.md 9章): 砂術に応えて、駒の頭上に砂の砦が立ち上がり、
## 足元から明るい砂粒が駒の正面を昇って狭間のあいだに収まり、明るい波紋が広がる


func _init() -> void:
	hit = .40
	total = .62
	up = 150.0


func forms() -> Array:
	return [SandShape.of(card), SandForms.disc()]


func open() -> void:
	var fort := actor(92.0, near(0, 50), {"source": from, "pivot": Vector2(0, 0.5)})
	(
		fort
		. size(Vector2(1.0, 0.1), 0.0)
		. form(0.08)
		. meanwhile()
		. size(Vector2.ONE, 0.16, SandActor.OVER)
		. at(0.42)
		. crumble(0.20, Vector2.ZERO, 70.0)
	)
	var bead := actor(22.0, foot, {"shape": forms()[1], "hue": [Color.WHITE, colors[0], colors[0]]})
	bead.at(0.08).form(0.05).at(0.10).fly(near(0, 138), 0.28, SandActor.SOFT).crumble(0.08)
	tail(bead, 0.10, 0.28, 70, {"area": Vector2(4, 4)})
