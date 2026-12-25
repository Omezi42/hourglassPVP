class_name CardMatchDamageAssist
extends Control
## 盤面総攻撃力(打点アシスト)表示(GameDesign.md 9章)。
## 自陣の即時攻撃可能な総打点を算出し、相手の守護の有無やリーサル(トドメ)の
## 機会をひと目で把握できるように支援する。
##
## **相手の体力の溝の右隣へ、枠を持たない文字として置く**(GameDesign.md 9章
## 「対局画面の見た目」)。枠で囲うとボタンに見えるため、山札の字と同じ書き方にする。

## 数字と2行目の字の大きさ(見出しに対する比)と、行の送り。
const VALUE_FONT := 1.3
const NOTE_FONT := 1.2
const LINE_PITCH := 1.6
const VALUE_GAP := 0.45
const LETHAL_PULSE_SPEED := 0.01
## 「決着可能」に変わった瞬間の光(GameDesign.md 9章)。脈打ちだけでは変わった瞬間に気づきにくい。
const LETHAL_FLASH_DURATION := 0.7
const LETHAL_FLASH_GROW := 0.35
const LETHAL_FLASH_RADII := Vector2(4.2, 1.7)
const LETHAL_FLASH_ALPHA := 0.45

var _screen: Control
var _font: Font
var _px := 14
var _total_attack := 0
var _has_guard := false
var _is_lethal := false
var _ready_count := 0
var _lethal_flash := 0.0
var _flash_tween: Tween


func _init(screen: Control) -> void:
	_screen = screen
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_font = TextGlyphs.ui_font()


## 見出しの左下が `assist_position` に来るように置く(`CardMatchArrange`)。
func place() -> void:
	var layout := CardMatchLayout.current()
	_px = layout.assist_font
	position = layout.assist_position
	queue_redraw()


func _process(_delta: float) -> void:
	if visible and _is_lethal:
		queue_redraw()


func sync() -> void:
	var state: MatchState = _screen.state
	if state == null or state.is_match_over() or not _screen.is_interactive():
		visible = false
		_is_lethal = false
		return

	if state.current_turn != _screen.my_side:
		visible = false
		_is_lethal = false
		return

	_total_attack = 0
	_ready_count = 0
	var my_side: int = _screen.my_side
	var foe_side := MatchState.other_side(my_side)

	for i in MatchState.BOARD_SIZE:
		var unit: CardInstance = state.board[my_side][i]
		if unit != null and unit.can_attack():
			# 連撃は1ターンに2回殴れるため、残りの回数ぶんを数える。
			var swings: int = maxi(unit.max_attacks() - unit.attacks_this_turn, 0)
			_total_attack += CardDuelEffects.strike_power(unit) * swings
			_ready_count += 1

	_has_guard = false
	for i in MatchState.BOARD_SIZE:
		var foe_unit: CardInstance = state.board[foe_side][i]
		if foe_unit != null and foe_unit.has_keyword(CardEnums.Keyword.GUARD):
			_has_guard = true
			break

	var foe_hp: int = state.hp[foe_side]
	var was_lethal := _is_lethal
	_is_lethal = not _has_guard and _total_attack >= foe_hp and foe_hp > 0
	if _is_lethal and not was_lethal:
		_play_lethal_flash()

	visible = _ready_count > 0 or _total_attack > 0
	queue_redraw()


func _draw() -> void:
	if not visible:
		return
	var palette := SandPalette.today()
	var head := "総打点" if _has_guard else "直接打点"
	_text(Vector2.ZERO, head, _px, palette.soft)
	var value_px := roundi(_px * VALUE_FONT)
	var value_at := Vector2(_width(head, _px) + _px * VALUE_GAP, 0.0)
	_text(value_at, str(_total_attack), value_px, palette.soft if _has_guard else palette.text)
	var note_at := Vector2(0.0, _px * LINE_PITCH)
	var note_px := roundi(_px * NOTE_FONT)
	if _is_lethal:
		_draw_lethal(note_at, note_px, palette)
	elif _has_guard:
		_text(note_at, "守護あり", note_px, palette.soft)


func _draw_lethal(at: Vector2, px: int, palette: SandPalette) -> void:
	var pulse := (sin(Time.get_ticks_msec() * LETHAL_PULSE_SPEED) + 1.0) * 0.5
	var color := palette.accent.lerp(palette.text, pulse * 0.6)
	var grown := roundi(px * (1.0 + LETHAL_FLASH_GROW * _lethal_flash))
	if _lethal_flash > 0.0:
		var middle := at + Vector2(_width("決着可能", grown) * 0.5, -px * 0.36)
		var tone := Color(palette.accent, LETHAL_FLASH_ALPHA * _lethal_flash)
		UiKit.glow(get_canvas_item(), middle, LETHAL_FLASH_RADII * px, tone)
		color = color.lerp(Color.WHITE, _lethal_flash)
	_text(at, "決着可能", grown, color)


func _play_lethal_flash() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_lethal_flash, 1.0, 0.0, LETHAL_FLASH_DURATION)


func _set_lethal_flash(value: float) -> void:
	_lethal_flash = value
	queue_redraw()


func _width(value: String, px: int) -> float:
	return _font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _text(pos: Vector2, value: String, px: int, color: Color) -> void:
	draw_string(_font, pos, value, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
