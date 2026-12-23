class_name BossStandings
extends Control
## 今週の主の順位表(GameDesign.md 27章「今週の主の画面」)。空へ直に書いた行を並べ、自分の行を黒い帯で示す。
## 上位20人に入っていなければ、最下段に自分の行を「圏外」として固定する。

const LOADING := "順位表を読み込んでいます"
const LOAD_FAILED := "順位表を取得できませんでした"
const NO_RECORD := "まだ今週の記録がありません"
const SIGN_IN_NOTE := "サインインすると順位に載ります"
const NAMELESS := "(名無し)"
const OUTSIDE := "圏外"
const PODIUM := 3
const HEAD_PX := Vector2i(15, 20)
const ROW_PX := Vector2i(18, 22)
const SUB_PX := Vector2i(14, 20)
const HEAD_Y := Vector2(22.0, 26.0)
const HEAD_STEP := 26.0
const LIST_TOP := Vector2(34.0, 68.0)
const ROW_TALL := Vector2(40.0, 58.0)
const PAD := 12.0
const RANK_X := Vector2(26.0, 26.0)
const NAME_X := Vector2(60.0, 46.0)
const SUB_COLUMN := 110.0
const COLUMN_GAP := 12.0
const BASELINE := 0.36
## 縦は1行を2段にし、上に名前・下に競う数字(行の高さに対する、字の足元)。
const TWO_ROWS := Vector2(0.43, 0.86)
const LINE_ALPHA := 0.18
const BAND_ALPHA := 0.85
const SCROLL_ROOM := 12.0

var _portrait := false
var _boss: SoloGateData
var _uid := ""
var _rows: Array = []
var _message := ""
## 上位に入っていない自分の記録 `{"name", "turns", "hp"}`。
var _own: Dictionary = {}
## 開いた回の識別。読み込み中に開き直されたら、古い結果は捨てる。
var _generation := 0
var _scroll := ScrollContainer.new()
var _list := Control.new()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_scroll)
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.draw.connect(_draw_list)
	_scroll.add_child(_list)
	add_child(_scroll)


func arrange(area: Rect2, portrait: bool) -> void:
	_portrait = portrait
	position = area.position
	size = area.size
	SandScroll.dress(_scroll, 1.0, true)
	_line_up()


func open(week: String, uid: String) -> void:
	_generation += 1
	var generation := _generation
	_boss = WeeklyBoss.boss_of(week)
	_uid = uid
	_message = LOADING
	_own = {}
	if not WeeklyBossBoard.has_cache(week):
		_rows = []
	_line_up()
	var found: Variant = await WeeklyBossBoard.load_top(week)
	if generation != _generation:
		return
	_rows = found if found is Array else []
	_message = "" if found is Array else LOAD_FAILED
	if _message.is_empty() and _rows.is_empty():
		_message = NO_RECORD
	var best := SoloProgress.weekly_best(uid, week)
	if not uid.is_empty() and not best.is_empty() and WeeklyBossBoard.rank_in(_rows, uid) == 0:
		_own = {
			"name": AccountService.display_name_or_default(),
			"turns": best["turns"],
			"hp": best["hp"],
		}
	_line_up()


func _pick(pair: Vector2) -> float:
	return pair.y if _portrait else pair.x


func _line_up() -> void:
	var tall := _pick(ROW_TALL)
	var foot := tall if not _own.is_empty() or _uid.is_empty() else 0.0
	_scroll.position = Vector2(0.0, _pick(LIST_TOP))
	_scroll.size = Vector2(size.x, size.y - _pick(LIST_TOP) - foot)
	_list.custom_minimum_size = Vector2(size.x - SCROLL_ROOM, _rows.size() * tall)
	_list.queue_redraw()
	queue_redraw()


func _draw() -> void:
	if _boss == null:
		return
	var palette := SandPalette.today()
	var px := HEAD_PX.y if _portrait else HEAD_PX.x
	var room := size.x - PAD * 2.0
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var head := Vector2(PAD, _pick(HEAD_Y))
	for row in SandText.lines(WeeklyBoss.contest_text(_boss), px, room):
		SandText.line(self, row, head, px, palette.accent)
		head.y += HEAD_STEP
	var tall := _pick(ROW_TALL)
	if not _message.is_empty() and _rows.is_empty():
		var at := Vector2(PAD, _pick(LIST_TOP) + tall)
		SandText.line(self, _message, at, px, palette.soft, left, room)
	if _uid.is_empty():
		var note := Vector2(PAD, size.y - tall + HEAD_STEP)
		for row in SandText.paragraph(SIGN_IN_NOTE, px, room):
			SandText.line(self, row, note, px, palette.soft)
			note.y += HEAD_STEP
	elif not _own.is_empty():
		_draw_row(self, size.y - tall, 0, _own, true)


func _draw_list() -> void:
	for i in _rows.size():
		var row: Dictionary = _rows[i]
		var mine := not _uid.is_empty() and str(row.get("uid", "")) == _uid
		_draw_row(_list, i * _pick(ROW_TALL), i + 1, row, mine)


## 1行。`rank` が0なら「圏外」。
func _draw_row(item: Control, top: float, rank: int, row: Dictionary, mine: bool) -> void:
	var palette := SandPalette.today()
	var tall := _pick(ROW_TALL)
	var wide := size.x - SCROLL_ROOM
	if mine:
		item.draw_rect(Rect2(0.0, top, wide, tall), Color(palette.plate_low, BAND_ALPHA))
	var line := Rect2(PAD, top + tall - 1.0, wide - PAD * 2.0, 1.0)
	item.draw_rect(line, Color(palette.soft, LINE_ALPHA))
	var px := ROW_PX.y if _portrait else ROW_PX.x
	var base := top + tall * 0.5 + px * BASELINE
	var rank_at := Vector2(_pick(RANK_X), base)
	var rank_color := palette.accent if rank > 0 and rank <= PODIUM else palette.soft
	var center := HORIZONTAL_ALIGNMENT_CENTER
	var sub_px := SUB_PX.y if _portrait else SUB_PX.x
	var name_at := Vector2(_pick(NAME_X), base)
	if rank > 0:
		SandText.line(item, str(rank), rank_at, px, rank_color, center)
	else:
		var wide_rank := SandText.line(item, OUTSIDE, rank_at, sub_px, rank_color, center)
		name_at.x = maxf(name_at.x, rank_at.x + wide_rank * 0.5 + COLUMN_GAP)
	var turns := int(row["turns"])
	var hp := int(row["hp"])
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var end := wide - PAD
	if not _portrait:
		var other := WeeklyBoss.other_text(_boss, turns, hp)
		SandText.line(item, other, Vector2(end, base), sub_px, palette.soft, right)
		end -= SUB_COLUMN
	var main_y := top + tall * TWO_ROWS.y if _portrait else base
	var main := WeeklyBoss.main_text(_boss, turns, hp)
	var used := SandText.line(item, main, Vector2(end, main_y), px, palette.text, right)
	if _portrait:
		name_at.y = top + tall * TWO_ROWS.x
		used = 0.0
	var name := str(row.get("name", ""))
	var room := end - used - COLUMN_GAP - name_at.x
	var left := HORIZONTAL_ALIGNMENT_LEFT
	SandText.line(
		item, NAMELESS if name.is_empty() else name, name_at, px, palette.text, left, room
	)
