extends SandPlay
## ドリルの登場(GameDesign.md 9章): 登場で、駒の手前に砂の錐が渦を巻いて立ち、回りながら砂の面へねじ
## 込まれて、足元から石くずが噴き上がる(貫通の印)


func _init() -> void:
	hit = .30
	total = 1.05


func sound() -> int:
	return SoundBank.Sfx.SIG_DRILL


func open() -> void:
	var top := near(0, 128)
	var low := near(0, 6)
	var bit := whirl(520, top, 96.0, Vector2(2.0, 36.0), 3.4)
	bit.form(0.24).at(0.26).fly(low, 0.14, SandActor.IN).shake(Vector2(3, 2), 7.0, 0.34)
	bit.at(0.56).by(Vector2(0, 26), 0.24).meanwhile().crumble(0.34)
	var chips := {"hue": dust(from), "area": Vector2(12, 4), "wild": Vector2(420, 220), "size": 4.4}
	chips["floor"] = from.y + 10.0
	chips["life"] = 0.6
	jet(low, 0.38, 0.34, 150, Vector2(0, -330), chips)
	ripple(from, 128.0, 0.40)
	ripple(from, 92.0, 0.56)
