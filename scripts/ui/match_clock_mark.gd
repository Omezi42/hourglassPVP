class_name MatchClockMark
extends Control
## 手番の板の持ち時間(GameDesign.md 5章・9章)。いま手番の側の残り時間を1つだけ出す。
## 数字と、板の上の縁に敷いた砂の帯(右から減る)。時計を持たない対局は「∞」で、砂は減らない。

const CRITICAL_SECONDS := 15.0
const INFINITY_TEXT := "∞"
const PULSE_SPEED := 8.0
const BAND_HEIGHT := 5.0
const BAND_RAISE := 3.0

## 残り秒。負なら時計を持たない対局。
var seconds := -1.0
var total := MatchClock.DEFAULT_TURN_SECONDS
## いま自分の手番か。残り15秒の脈打ちは自分の手番だけに出す。
var my_turn := false
var label_font := 26
## 板の上の縁の砂。長さは拡大だけで変える(描き直さない)。
var band := ColorRect.new()

var _shown := ""
var _time := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_process(false)


func set_time(remaining: float, turn_total: float, is_my_turn: bool) -> void:
	seconds = remaining
	total = turn_total
	my_turn = is_my_turn
	band.scale.x = clampf(seconds / maxf(total, 1.0), 0.0, 1.0) if seconds >= 0.0 else 1.0
	set_process(_critical())
	if not _critical():
		_time = 0.0
	_sync_color()
	var text := time_text()
	if text != _shown:
		_shown = text
		queue_redraw()


func time_text() -> String:
	if seconds < 0.0:
		return INFINITY_TEXT
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]


func _critical() -> bool:
	return seconds >= 0.0 and seconds <= CRITICAL_SECONDS and my_turn


func _process(delta: float) -> void:
	_time += delta
	_sync_color()


func _sync_color() -> void:
	var palette := SandPalette.today()
	var low := seconds >= 0.0 and seconds <= CRITICAL_SECONDS
	band.color = SandPalette.danger if low else palette.accent
	var pulse := (cos(_time * PULSE_SPEED) + 1.0) * 0.5
	modulate = palette.text
	if low:
		modulate = SandPalette.danger.lerp(palette.text, 0.5 * pulse if _critical() else 0.0)


func _draw() -> void:
	var font := TextGlyphs.ui_font()
	var text := time_text()
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font).x
	var at := Vector2(size.x - width, size.y * 0.46 + label_font * SandSlab.BASELINE)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, label_font)
