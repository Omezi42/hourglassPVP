extends SandPlay
## ピボットの効果(GameDesign.md 9章): 設置で、対象の足元に砂の矢印の輪が寝て現れ、
## 半回転しながら砂を巻き上げたところで、対象がくるりと返る


func _init() -> void:
	hit = .52
	total = .74


func open() -> void:
	var plate := actor(168.0, base(0), {"source": from, "flat": 0.34})
	(
		plate
		. form(0.24)
		. at(0.18)
		. turn(PI * 1.5, 0.36, SandActor.SOFT)
		. meanwhile()
		. grow(1.12, 0.36)
		. at(0.54)
		. crumble(0.20, Vector2(0, -20), 0.0)
	)
	flow(from, base(0), 0.0, 0.22, 90, 30.0, {"spread": Vector2(70, 12)})
	var wind := whirl(260, base(0), 120.0, Vector2(64, 40), 2.8)
	wind.at(0.28).form(0.22).at(0.50).crumble(0.18)
