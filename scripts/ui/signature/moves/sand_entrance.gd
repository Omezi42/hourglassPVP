extends SandPlay
## サンドの登場(GameDesign.md 9章): 登場で、立ち上がると同時に足元を砂の輪がひと回りしながら広がり、
## 波紋が1つ走って、くぼみの縁から砂粒がさらさらと外へこぼれる


func _init() -> void:
	hit = .30
	total = .92


func sound() -> int:
	return SoundBank.Sfx.SIG_SAND


func open() -> void:
	var circle := whirl(240, from, 7.0, Vector2(52, 64), 3.2)
	circle.at(0.06).form(0.22).meanwhile().grow(1.45, 0.62, SandActor.OUT).at(0.50).crumble(0.34)
	ripple(from, 132.0, 0.30)
	for way: float in [-1.0, 1.0]:
		var rim := from + Vector2(way * 74.0, 2.0) * zoom
		var spill := {"hue": dust(from), "area": Vector2(16, 4), "floor": from.y + 8.0, "life": 0.5}
		jet(rim, 0.30, 0.46, 70, Vector2(way * 130.0, -70.0), spill)
