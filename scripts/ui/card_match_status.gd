class_name CardMatchStatus
extends Control
## 対局画面の状態表示(対象選択の案内・通信待ちの文言・バージョン)。
## 案内と通信待ちは手番の板の上へ直に書く。盤面へ重ねると、選ばせたい駒そのものを隠すため。

## 通信待ちの「...」演出。他の待機表示(ルームマッチ画面等)と同じ間隔・打ち方に揃える
## (GameDesign.md 9章)。
const BUSY_DOTS_MAX := 3
const BUSY_DOTS_INTERVAL := 0.5
const WAITING_FONT := 22
const WAITING_FONT_PORTRAIT := 28
const VERSION_ALPHA := 0.5
## 案内の2行の高さ(案内の範囲に対する比)と、左の色の線。
const HEAD_AT := 0.46
const SUB_AT := 0.86
const LINE_WIDTH := 3.0
const LINE_GAP := 12.0
const LINE_INSET := 7.0

var waiting_text := ""
var targeting := false
## 2段の対象選択の札なら、いま何段目か(GameDesign.md 9章。1か2)。普通の対象選択は 0。案内の文言が変わる。
var stage := 0
## 反転を封じられている間(ジェイラー。GameDesign.md 9章)。押せない理由を、対象選択の案内と同じ席へ出す。
var jailed := false
var _dot_count := 0
var _dots_timer: Timer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dots_timer = Timer.new()
	_dots_timer.wait_time = BUSY_DOTS_INTERVAL
	_dots_timer.timeout.connect(_on_dots_timeout)
	add_child(_dots_timer)


func set_waiting(text: String) -> void:
	waiting_text = text
	_dot_count = 0
	if text.is_empty():
		_dots_timer.stop()
	else:
		_dots_timer.start()
	queue_redraw()


func _on_dots_timeout() -> void:
	_dot_count = (_dot_count % BUSY_DOTS_MAX) + 1
	queue_redraw()


func set_targeting(value: bool, p_stage := 0) -> void:
	if targeting == value and stage == p_stage:
		return
	targeting = value
	stage = p_stage
	queue_redraw()


func set_jailed(value: bool) -> void:
	if jailed == value:
		return
	jailed = value
	queue_redraw()


## 板の中央に案内を出しているか。縦ではその間、コインと時計が席を空ける。
func prompting() -> bool:
	return targeting or jailed


func _draw() -> void:
	_draw_version()
	if not waiting_text.is_empty():
		_draw_waiting()
	elif targeting:
		_draw_target_prompt()
	elif jailed:
		_draw_note("反転できない", "ジェイラーの封じ", SandPalette.danger)


func _draw_version() -> void:
	var layout := CardMatchLayout.current()
	var font := TextGlyphs.ui_font()
	var text := GameVersion.display()
	var at := layout.version_position
	var px := layout.version_font
	if layout.version_right:
		at.x -= font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var color := Color(SandPalette.today().ink, VERSION_ALPHA)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)


## 通信待ち。板の上の部品を板の色で覆い、まん中へ1行で書く(待っているあいだは何も押せないため)。
func _draw_waiting() -> void:
	var layout := CardMatchLayout.current()
	var palette := SandPalette.today()
	var rail := layout.rail_rect
	UiKit.vgrad(
		get_canvas_item(),
		UiKit.rr(rail.grow_side(SIDE_BOTTOM, -rail.size.y * 0.1), 0.0),
		[[0.0, palette.plate_hi], [1.0, palette.plate_low]]
	)
	var font := TextGlyphs.ui_font()
	var px := WAITING_FONT_PORTRAIT if layout.portrait else WAITING_FONT
	# 点の数で字が動かないよう、いちばん長い形の幅で左端を決める。
	var widest := waiting_text + ".".repeat(BUSY_DOTS_MAX)
	var width := font.get_string_size(widest, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(rail.get_center().x - width * 0.5, rail.position.y + rail.size.y * 0.46)
	at.y += px * SandSlab.BASELINE
	var text := waiting_text + ".".repeat(_dot_count)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, palette.text)


func _draw_target_prompt() -> void:
	if stage == 2:
		_draw_note("味方を選ぶ", "他を押すと戻る", SandPalette.select)
	elif stage == 1:
		_draw_note("相手を選ぶ", "他を押すと取消", SandPalette.select)
	else:
		_draw_note("対象を選ぶ", "他を押すと取消", SandPalette.select)


func _draw_note(head: String, sub: String, accent: Color) -> void:
	var layout := CardMatchLayout.current()
	var rect := layout.prompt_rect
	var font := TextGlyphs.ui_font()
	var head_px := layout.prompt_font
	var sub_px := layout.prompt_small_font
	var head_width := font.get_string_size(head, HORIZONTAL_ALIGNMENT_LEFT, -1, head_px).x
	var sub_width := font.get_string_size(sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px).x
	var left := rect.get_center().x - (maxf(head_width, sub_width) + LINE_GAP) * 0.5
	var line := Rect2(
		left, rect.position.y + LINE_INSET, LINE_WIDTH, rect.size.y - LINE_INSET * 2.0
	)
	draw_rect(line, accent)
	var head_at := Vector2(left + LINE_GAP, rect.position.y + rect.size.y * HEAD_AT)
	var sub_at := Vector2(left + LINE_GAP, rect.position.y + rect.size.y * SUB_AT)
	draw_string(font, head_at, head, HORIZONTAL_ALIGNMENT_LEFT, -1, head_px, accent)
	var soft := SandPalette.today().soft
	draw_string(font, sub_at, sub, HORIZONTAL_ALIGNMENT_LEFT, -1, sub_px, soft)
