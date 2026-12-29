extends SandPlay
## グラスの登場(GameDesign.md 9章): 登場で、駒の前に透き通った砂のグラスが立ち、
## 照りが斜めに一度走り抜けて、縁で星がきらりと瞬いてから薄れる(硝子の印)


func _init() -> void:
	hit = .30
	total = 1.0


func sound() -> int:
	return SoundBank.Sfx.SIG_GLASS


func forms() -> Array:
	return [SandShape.of(card), motif("twin", SandShape.COARSE)]


func open() -> void:
	var pale := hues(UiPalette.GLASS_TINT)
	var cup := actor(146.0, near(0, 78), {"hue": pale, "source": near(0, 10), "alpha": 0.8})
	cup.at(0.10).form(0.24).at(0.46).shake(Vector2(2.5, 0), 5.0, 0.24).at(0.72).crumble(
		0.26, Vector2(0, -30), 0.0
	)
	var shine := {
		"hue": [Color.WHITE], "area": Vector2(4, 20), "life": 0.16, "fall": 0.0, "size": 3.6
	}
	trace(span(near(-46, 24), near(44, 134)), 0.36, 0.20, 120, Vector2.ZERO, shine)
	var star := actor(
		40.0, near(40, 140), {"shape": forms()[1], "hue": [Color.WHITE, pale[0], pale[1]]}
	)
	star.at(0.52).form(0.07).meanwhile().spin(0.8, 0.30).at(0.70).crumble(0.14, Vector2.ZERO, 0.0)
	ripple(from, 104.0, 0.30)
