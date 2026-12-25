extends SandPlay
## アイの効果(GameDesign.md 9章): 設置で、対象の前に砂の目が開いて瞳の砂が渦を巻き、
## にらみが利いたところで目が閉じて対象が返る(にらまれてひっくり返る)


func _init() -> void:
	hit = .56
	total = .78


func open() -> void:
	var spot := over(0, 34)
	var eye := actor(128.0, spot, {"source": from})
	eye.size(Vector2(1.0, 0.08), 0.0).form(0.22).at(0.16).size(Vector2.ONE, 0.14, SandActor.OVER)
	eye.at(0.46).size(Vector2(1.0, 0.06), 0.10, SandActor.IN).crumble(0.16, Vector2.ZERO, 30.0)
	var pupil := whirl(
		150, spot, 1.0, Vector2(20, 26), 3.0, [colors[2], (colors[2] as Color).darkened(0.4)]
	)
	pupil.at(0.24).form(0.06).meanwhile().grow(0.35, 0.24, SandActor.IN).at(0.46).crumble(0.08)
	flow(from, spot, 0.0, 0.2, 70, 60.0, {"spread": Vector2(50, 16)})
