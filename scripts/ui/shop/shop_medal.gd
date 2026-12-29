class_name ShopMedal
extends RefCounted
## アイコンの紋章を、1枚の丸い札として描く(GameDesign.md 21章)。砂の並びにも、日の前の見本にも同じ絵を使う。

const RIM := 0.13
const THICK := Vector2(0.05, 0.03)
const EMBLEM := 0.82
const SEGMENTS := 48


static func paint(canvas: CanvasItem, id: String, at: Vector2, radius: float) -> void:
	var palette := SandPalette.today()
	var ci := canvas.get_canvas_item()
	var disc := Vector2.ONE * radius
	UiKit.fill(ci, UiKit.ellipse(at + THICK * radius, disc, SEGMENTS), palette.ink)
	var rim := [[0.0, palette.sand_hi], [0.5, palette.sand_low], [1.0, palette.ink_soft]]
	UiKit.vgrad(ci, UiKit.ellipse(at, disc, SEGMENTS), rim)
	var inner := disc * (1.0 - RIM)
	var plate := [[0.0, palette.plate_low], [1.0, palette.plate_hi]]
	UiKit.vgrad(ci, UiKit.ellipse(at, inner, SEGMENTS), plate)
	var texture := UserProfileLibrary.get_icon_texture(id)
	if texture != null:
		var half := inner * EMBLEM
		canvas.draw_texture_rect(texture, Rect2(at - half, half * 2.0), false)
