class_name RankLedger
extends Control
## 坂の下の砂に書く順位表(GameDesign.md 28章「ランク画面」「今週のランク勝利数」)。
## 今シーズンのランキングと今週の勝利数で同じ表を使う。自分の行は黒い帯にし、最下段にも固定する。

const LOADING := "順位表を読み込んでいます"
const LOAD_FAILED := "順位表を取得できませんでした"
const LOAD_FAILED_HINT := "通信状況を確認してください"
const SIGN_IN_NOTE := "サインインすると順位に載ります"
const OUTSIDE := "圏外"
const NAMELESS := "(名無し)"
const WINS := "%d勝"
const PODIUM := 3
const BAND_ALPHA := 0.9
const TITLE_ALPHA := 0.75
const EMPTY_STAR_ALPHA := 0.25
const STAR := 0.42
const STAR_STEP := 0.98
const ICON := 0.72
const ICON_ART := 0.5
const SHOW_SECONDS := 0.2
const TITLE_GAP := 14.0
const BAR_ROOM := 14.0

var _plan := Plan.new()
var _title := ""
var _note := ""
var _message := ""
var _rows: Array[Row] = []
## 最下段に固定する自分の行。無ければ null。
var _own: Row
var _unsigned := false
var _scroll := ScrollContainer.new()
var _list := Control.new()
var _tween: Tween


## 1行ぶん。`rank` が 0 なら「圏外」、`wins` が負なら段位の行。
class Row:
	extends RefCounted
	var rank := 0
	var name := ""
	var icon_id := UserProfileLibrary.DEFAULT_ICON_ID
	var title := ""
	var standing: RankStanding
	var wins := -1
	var mine := false


## 横と縦の座標の組。横の位置は表の左端(`area`)から、右の列は右端から。
class Plan:
	extends RefCounted
	var area := Rect2(620.0, 430.0, 604.0, 278.0)
	var title_y := 26.0
	var title_px := 27
	var note_px := 15
	var list_y := 40.0
	var row := 34.0
	var px := 18
	var small_px := 13
	var rank_x := 36.0
	var icon_x := 64.0
	var name_x := 86.0
	var tier_right := 92.0
	var stars_right := 68.0


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.area = Rect2(36.0, 806.0, 648.0, 438.0)
	plan.title_y = 36.0
	plan.title_px = 36
	plan.note_px = 21
	plan.list_y = 60.0
	plan.row = 54.0
	plan.px = 25
	plan.small_px = 18
	plan.rank_x = 54.0
	plan.icon_x = 92.0
	plan.name_x = 120.0
	plan.tier_right = 120.0
	plan.stars_right = 94.0
	return plan


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_scroll)
	_list.mouse_filter = Control.MOUSE_FILTER_PASS
	_list.draw.connect(_draw_list)
	_scroll.add_child(_list)
	add_child(_scroll)


func compose(portrait: bool) -> void:
	_plan = _portrait_plan() if portrait else Plan.new()
	position = _plan.area.position
	size = _plan.area.size
	SandScroll.dress(_scroll)
	_line_up()


## 見出しを替えて、読み込みを待つ。`own` は、読まなくても分かっている自分の行。
func expect(title: String, note: String, own: Row = null) -> void:
	_title = title
	_note = note
	_rows = []
	_own = own
	_unsigned = false
	_message = LOADING
	_line_up()


## 読み終えた。`own` は一覧に居ても居なくても最下段に出す自分の行(無ければ null)。
func show_rows(rows: Array[Row], own: Row, empty_text: String) -> void:
	_rows = rows
	_own = own
	_message = empty_text if rows.is_empty() else ""
	_line_up()
	_scroll.scroll_vertical = 0
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_list.modulate.a = 0.0
	_tween = create_tween()
	_tween.tween_property(_list, "modulate:a", 1.0, SHOW_SECONDS)


func show_failure(own: Row) -> void:
	show_rows([], own, LOAD_FAILED)


## サインインしていない。自分の行の場所に1行だけ出す。
func ask_to_sign_in() -> void:
	_unsigned = true
	_line_up()


func _line_up() -> void:
	var foot := _plan.row if _own != null or _unsigned else 0.0
	_scroll.position = Vector2(-BAR_ROOM, _plan.list_y)
	_scroll.size = Vector2(size.x + BAR_ROOM * 2.0, size.y - _plan.list_y - foot)
	_list.custom_minimum_size = Vector2(size.x + BAR_ROOM, _rows.size() * _plan.row)
	_list.queue_redraw()
	queue_redraw()


func _draw() -> void:
	var palette := SandPalette.today()
	var title_at := Vector2(0.0, _plan.title_y)
	SandText.title(self, _title, title_at, _plan.title_px, palette.ink, 1.0)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var note_at := Vector2(size.x, _plan.title_y)
	SandText.line(self, _note, note_at, _plan.note_px, palette.ink_soft, right)
	var at := Vector2(0.0, _plan.list_y + _plan.row)
	SandText.line(self, _message, at, _plan.px, palette.ink)
	if _message == LOAD_FAILED:
		at.y += _plan.row
		SandText.line(self, LOAD_FAILED_HINT, at, _plan.note_px, palette.ink_soft)
	if _own != null:
		_draw_row(self, Vector2(0.0, size.y - _plan.row), _own)
	elif _unsigned:
		at.y = size.y - _plan.row * 0.5
		SandText.line(self, SIGN_IN_NOTE, at, _plan.note_px, palette.ink_soft)


func _draw_list() -> void:
	for i in _rows.size():
		_draw_row(_list, Vector2(BAR_ROOM, i * _plan.row), _rows[i])


func _draw_row(item: Control, at: Vector2, row: Row) -> void:
	var palette := SandPalette.today()
	var ink := palette.ink
	if row.mine:
		ink = palette.accent
		var band := Rect2(at.x - BAR_ROOM, at.y, size.x + BAR_ROOM * 2.0, _plan.row)
		item.draw_rect(band, Color(palette.plate_low, BAND_ALPHA))
	var px := _plan.px
	var middle := at.y + _plan.row * 0.5
	var base := middle + px * SandWord.BASELINE
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var rank_px := px if row.rank > 0 else _plan.small_px + 2
	var rank := str(row.rank) if row.rank > 0 else OUTSIDE
	SandText.line(item, rank, Vector2(at.x + _plan.rank_x, base), rank_px, ink, right)
	_draw_icon(item, Vector2(at.x + _plan.icon_x, middle), row, palette)
	var end := at.x + size.x
	var used := _draw_wins(item, Vector2(end, base), row, ink)
	if row.wins < 0:
		used = _draw_standing(item, Vector2(end, base), row, ink)
	var name_at := Vector2(at.x + _plan.name_x, base)
	var room := end - used - TITLE_GAP - name_at.x
	var left := HORIZONTAL_ALIGNMENT_LEFT
	var name := row.name if not row.name.is_empty() else NAMELESS
	var wide := SandText.line(item, name, name_at, px, ink, left, room)
	room -= wide + TITLE_GAP
	# 称号は、縮めずに入る幅が残っているときだけ。
	if SandText.width_of(row.title, _plan.small_px) <= room:
		name_at.x += wide + TITLE_GAP
		SandText.line(item, row.title, name_at, _plan.small_px, Color(ink, TITLE_ALPHA))


func _draw_icon(item: Control, center: Vector2, row: Row, palette: SandPalette) -> void:
	var ground := palette.accent if row.mine else palette.plate_low
	var radius := _plan.px * ICON
	UiKit.fill(item.get_canvas_item(), UiKit.ellipse(center, Vector2.ONE * radius), ground)
	var texture := UserProfileLibrary.get_icon_texture(row.icon_id)
	if texture == null:
		return
	var half := Vector2.ONE * _plan.px * ICON_ART
	var tone := palette.plate_low if row.mine else palette.text
	item.draw_texture_rect(texture, Rect2(center - half, half * 2.0), false, tone)


## 今週の勝ち数。使った幅を返す。
func _draw_wins(item: Control, at: Vector2, row: Row, ink: Color) -> float:
	if row.wins < 0:
		return 0.0
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	return SandText.line(item, WINS % row.wins, at, _plan.px, ink, right)


## 帯と階級、右端に★(プラチナはレート)。使った幅を返す。
func _draw_standing(item: Control, at: Vector2, row: Row, ink: Color) -> float:
	var standing := row.standing
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var tier_at := at - Vector2(_plan.tier_right, 0.0)
	var wide := SandText.line(item, standing.label(), tier_at, _plan.px, ink, right)
	if standing.tier == RankRules.PLATINUM_KEY:
		SandText.line(item, str(standing.rating), at, _plan.px, ink, right)
		return _plan.tier_right + wide
	var star := Vector2(at.x - _plan.stars_right, at.y - _plan.px * SandWord.BASELINE)
	for i in RankRules.star_requirement(standing.tier):
		var points := RankMedal.star_points(star, _plan.px * STAR)
		var tone := ink if i < standing.stars else Color(ink, EMPTY_STAR_ALPHA)
		ShapePaint.colored_polygon(item.get_canvas_item(), points, tone)
		star.x += _plan.px * STAR_STEP
	return _plan.tier_right + wide
