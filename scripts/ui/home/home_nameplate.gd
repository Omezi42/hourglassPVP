class_name HomeNameplate
extends SandTap
## ホーム左上の名札(アイコン・称号・表示名)。アカウントへの入口。横だけで使う。

const FACE := Vector2(300.0, 50.0)
const BADGE_RADIUS := 23.0
const ICON_SIDE := 30.0
const TEXT_X := 56.0
const TITLE_FONT := 13
const NAME_FONT := 20
const TITLE_Y := 18.0
const NAME_Y := 41.0
## 称号が無いときは、名前を高さの中央へ置く。
const NAME_ALONE_Y := 32.0
const BADGE_ALPHA := 0.85
const RING := 1.5
const PRESS_SINK := 2.0
const GUEST := "ゲスト"

var _icon: Texture2D
var _title := ""
var _name := GUEST


func _init() -> void:
	super()
	size = FACE
	tooltip_text = "アカウント"


func show_profile(display_name: String, icon_id: String, title_id: String) -> void:
	_icon = UserProfileLibrary.get_icon_texture(icon_id)
	_title = UserProfileLibrary.get_title_display(title_id)
	_name = display_name.strip_edges()
	if _name.is_empty():
		_name = GUEST
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var sink := Vector2(0.0, _press * PRESS_SINK)
	var center := Vector2(BADGE_RADIUS, size.y * 0.5) + sink
	var ci := get_canvas_item()
	var disc := UiKit.ellipse(center, Vector2.ONE * BADGE_RADIUS)
	UiKit.fill(ci, disc, Color(palette.plate_low, BADGE_ALPHA))
	UiKit.stroke(ci, disc, Color(palette.accent, 0.25 + 0.6 * _hover), RING)
	if _icon != null:
		var side := Vector2.ONE * ICON_SIDE
		draw_texture_rect(_icon, Rect2(center - side * 0.5, side), false)
	var room := size.x - TEXT_X
	var name_y := NAME_ALONE_Y
	if not _title.is_empty():
		SandText.line(
			self,
			_title,
			Vector2(TEXT_X, TITLE_Y) + sink,
			TITLE_FONT,
			palette.soft,
			HORIZONTAL_ALIGNMENT_LEFT,
			room
		)
		name_y = NAME_Y
	SandText.line(
		self,
		_name,
		Vector2(TEXT_X, name_y) + sink,
		NAME_FONT,
		palette.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		room
	)
