class_name MatchCoinMark
extends Button
## 手番の板のコイン(GameDesign.md 5章・9章)。後手だけが1度使える。使うと板から消える。

const LABEL := "コイン"
const INNER := 0.66
const DISABLED_ALPHA := 0.5
const PRESS_SINK := 2.0
const GAP := 0.9

var coin_radius := 12.0
var label_font := 17
## 縦では丸の下に字を置く。
var stacked := false

var _lit := 0.0
var _tween: Tween


func _init() -> void:
	SandSlab.strip_styles(self)
	mouse_entered.connect(_aim.bind(1.0))
	mouse_exited.connect(_aim.bind(0.0))
	button_down.connect(queue_redraw)
	button_up.connect(queue_redraw)


## 粒が流れ出す所(画面の上)。
func coin_global() -> Vector2:
	return get_global_transform() * _coin_at()


func _aim(target: float) -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	if not is_inside_tree() or (disabled and target > 0.0):
		return
	_tween = create_tween()
	_tween.tween_method(_set_lit, _lit, target, UiPalette.DUR_HOVER)


func _set_lit(value: float) -> void:
	_lit = value
	queue_redraw()


func _coin_at() -> Vector2:
	if stacked:
		return Vector2(size.x * 0.5, size.y * 0.36)
	return Vector2(coin_radius + 6.0, size.y * 0.5)


func _draw() -> void:
	var palette := SandPalette.today()
	var ci := get_canvas_item()
	var fade := DISABLED_ALPHA if disabled else 1.0
	var sink := PRESS_SINK if button_pressed or is_pressed() else 0.0
	var at := _coin_at() + Vector2(0.0, sink)
	var lit := 0.0 if disabled else _lit
	var metal := palette.accent.lightened(0.25 * lit)
	var radius := coin_radius * (1.0 + 0.08 * lit)
	UiKit.fill(ci, UiKit.ellipse(at, Vector2.ONE * radius), Color(metal, fade))
	UiKit.stroke(
		ci, UiKit.ellipse(at, Vector2.ONE * radius * INNER), Color(palette.plate_low, fade), 1.6
	)
	var font := TextGlyphs.ui_font()
	var width := font.get_string_size(LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font).x
	var text_at := Vector2(at.x + coin_radius * (1.0 + GAP), at.y + label_font * SandSlab.BASELINE)
	if stacked:
		text_at = Vector2(size.x * 0.5 - width * 0.5, size.y * 0.92 + sink)
	var color := Color(palette.text.lerp(palette.accent, lit), fade)
	draw_string(font, text_at, LABEL, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font, color)
