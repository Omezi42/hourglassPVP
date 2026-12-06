class_name AlmanacThemeHeading
extends Control
## 砂時計図鑑のテーマ順で、テーマごとの先頭へ置く見出し(GameDesign.md 9章)。
## 左にテーマ名、右に「所持 n / m」を紙へ直に刷り、下へ細い罫を引く(枠を持つUI部品にしない)。

const HEIGHT := 44.0
const NAME_SIZE := UiPalette.T_LEAD
const COUNT_SIZE := UiPalette.T_SMALL
const RULE_COLOR := Color(UiPalette.BRASS_DEEP, 0.45)
const RULE_WIDTH := 1.0
const BASELINE_GAP := 8.0
const COUNT_WIDTH := 140.0
## 右の縦スクロールバーに掛からないよう空ける幅(札の列の間隔と同じ見積もり)。
const RIGHT_PAD := 18.0

var zoom := 1.0:
	set(value):
		zoom = value
		custom_minimum_size.y = HEIGHT * zoom
		queue_redraw()

var _name := ""
var _owned_text := ""
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = HEIGHT


func show_theme(theme_name: String, owned: int, total: int) -> void:
	_name = theme_name
	_owned_text = AlmanacGroups.owned_text(owned, total)
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	if _font == null:
		_font = get_theme_default_font()
		if _font == null:
			_font = ThemeDB.fallback_font
	var baseline := size.y - BASELINE_GAP * zoom
	var right := size.x - RIGHT_PAD * zoom
	var name_width := right - COUNT_WIDTH * zoom
	draw_string(
		_font,
		Vector2(0.0, baseline),
		_name,
		HORIZONTAL_ALIGNMENT_LEFT,
		name_width,
		_fitted_name_size(name_width),
		AlmanacEntry.INK
	)
	draw_string(
		_font,
		Vector2(right - COUNT_WIDTH * zoom, baseline),
		_owned_text,
		HORIZONTAL_ALIGNMENT_RIGHT,
		COUNT_WIDTH * zoom,
		int(COUNT_SIZE * zoom),
		AlmanacEntry.INK_SOFT
	)
	var rule_y := size.y - RULE_WIDTH
	draw_line(Vector2(0.0, rule_y), Vector2(right, rule_y), RULE_COLOR, RULE_WIDTH)


## 名前が幅に収まらないとき(「揺さぶりの一手(ソロモード)」など)は、下限まで文字を縮める。
func _fitted_name_size(width: float) -> int:
	var px := int(NAME_SIZE * zoom)
	var floor_px := int(COUNT_SIZE * zoom)
	while (
		px > floor_px and _font.get_string_size(_name, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width
	):
		px -= 1
	return px
