class_name CardRankScreen
extends SandScreen
## ランク画面(GameDesign.md 28章「ランク画面」)。空に自分の段位(`RankHead`)、坂に段位の道(`RankSlope`)、
## 砂に順位表(`RankLedger`)。順位表は今シーズンのランキングと今週のランク勝利数を切り替える。
##
## **ブロンズ〜プラチナまで全員を1本のランキングへ並べる。**並び順は
## `RankRules.progress_score()`が合成する単一のスコアで、帯・階級・★・レートの
## どこにいても一意に比較できる。

signal back_pressed

const TITLE := "ランク"
const SEASON_TITLE := "ランキング"
const SEASON_NOTE := "%d月 上位%d人"
const SEASON_EMPTY := "まだ今シーズンの対局記録がありません"
const WEEKLY_TITLE := "今週のランク勝利数"
const WEEKLY_NOTE := "上位%d人"
const WEEKLY_EMPTY := "まだ今週のランクマッチの勝利がありません"
const TO_WEEKLY := "今週の勝利数"
const TO_SEASON := "今シーズン"
const PRIZE_NOTE := "月末に受け取る砂金は、今シーズンの最高段位で決まる"
const PRIZE_LEADING := 1.5
## ランキングへ並べる上限(GameDesign.md 6章のクエリ方針と同じく、件数を絞って
## 複合インデックスのクエリを軽く保つ)。
const LEADERBOARD_LIMIT := 30

var _plan := Plan.new()
var _back := SandWord.make_back(TITLE)
var _switch := SandWord.make(TO_WEEKLY, SandWord.On.NIGHT)
var _head := RankHead.new()
var _slope := RankSlope.new()
var _ledger := RankLedger.new()
var _prize := PaintedShape.new(_paint_prize)
var _ceremony := CardSeasonCeremonyPanel.new()
## 順位表が今週のランク勝利数か。
var _weekly := false
## 読み込みの回の識別。読み込み中に切り替えられたら、古い結果は捨てる。
var _generation := 0


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	var switch_at := Vector2(1224.0, 54.0)
	var switch_px := 20
	var reach := SandWord.REACH
	var prize_at := Vector2(56.0, 640.0)
	var prize_px := 16
	var prize_room := 240.0


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.switch_at = Vector2(688.0, 70.0)
	plan.switch_px = 26
	plan.reach = Vector2(12.0, 24.0)
	plan.prize_at = Vector2(36.0, 770.0)
	plan.prize_px = 21
	plan.prize_room = 648.0
	return plan


func _init() -> void:
	super(RankSlope.POSE)
	visible = false
	middle.add_child(_slope.figure)
	for part: CanvasItem in [_head, _slope, _prize, _ledger, _back, _switch]:
		face.add_child(part)
	add_child(_ceremony)


func _ready() -> void:
	_back.pressed.connect(back_pressed.emit)
	_switch.pressed.connect(_on_switch_pressed)
	EscClose.attach(self, back_pressed.emit)
	apply_orientation(ScreenOrientation.is_portrait())


func open() -> void:
	WeeklyRankBoard.clear_cache()
	_show_own()
	if NetSession.client != null and NetSession.auth != null:
		var season_result := await RankProgress.ensure_current_season(
			NetSession.client, NetSession.auth.uid
		)
		_show_own()
		if bool(season_result.get("transitioned", false)):
			_ceremony.open(season_result)
	_read_board()


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = _portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	_place_switch()
	_head.compose(portrait)
	_slope.compose(portrait)
	_ledger.compose(portrait)
	_prize.repaint()


func _place_switch() -> void:
	_switch.label = TO_SEASON if _weekly else TO_WEEKLY
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	_switch.place(_plan.switch_at, _plan.switch_px, right, _plan.reach)


func _show_own() -> void:
	var standing := RankStanding.current()
	_head.show_standing(standing)
	_slope.show_standing(standing)


func _on_switch_pressed() -> void:
	_weekly = not _weekly
	_place_switch()
	_read_board()


func _read_board() -> void:
	_generation += 1
	if _weekly:
		_read_weekly(_generation)
	else:
		_read_season(_generation)


# --- 今シーズンのランキング ----------------------------------------------------


func _read_season(generation: int) -> void:
	var month := int(RankProgress.current_season_key().split("-")[1])
	var own := _own_row(0)
	own.standing = RankStanding.current()
	own.title = UserProfileLibrary.get_title_display(AccountService.title_id())
	_ledger.expect(SEASON_TITLE, SEASON_NOTE % [month, LEADERBOARD_LIMIT], own)
	if NetSession.client == null:
		_ledger.show_failure(own)
		return
	var docs: Variant = await NetSession.client.query_ranked_leaderboard(
		AccountService.COLLECTION, RankProgress.current_season_key(), LEADERBOARD_LIMIT
	)
	if generation != _generation:
		return
	if not docs is Array:
		_ledger.show_failure(own)
		return
	var my_uid := NetSession.auth.uid if NetSession.auth != null else ""
	var rows: Array[RankLedger.Row] = []
	for doc: Dictionary in docs:
		var row := _season_row(doc.get("fields", {}))
		row.rank = rows.size() + 1
		row.mine = my_uid != "" and str(doc.get("id", "")) == my_uid
		if row.mine:
			own.rank = row.rank
		rows.append(row)
	_ledger.show_rows(rows, own, SEASON_EMPTY)


func _season_row(fields: Dictionary) -> RankLedger.Row:
	var row := RankLedger.Row.new()
	row.name = str(fields.get("display_name", ""))
	row.icon_id = str(fields.get("icon_id", UserProfileLibrary.DEFAULT_ICON_ID))
	row.title = UserProfileLibrary.get_title_display(
		str(fields.get("title_id", UserProfileLibrary.DEFAULT_TITLE_ID))
	)
	row.standing = RankStanding.new()
	row.standing.tier = str(fields.get("rank_tier", RankRules.INITIAL_TIER))
	row.standing.stars = int(fields.get("rank_stars", 0))
	row.standing.rating = int(fields.get("rank_rating", RankRules.PLATINUM_START_RATING))
	return row


func _own_row(rank: int) -> RankLedger.Row:
	var row := RankLedger.Row.new()
	row.rank = rank
	row.mine = true
	row.name = AccountService.display_name_or_default()
	row.icon_id = AccountService.icon_id()
	return row


# --- 今週のランク勝利数 --------------------------------------------------------


func _read_weekly(generation: int) -> void:
	_ledger.expect(WEEKLY_TITLE, WEEKLY_NOTE % WeeklyRankBoard.LIMIT)
	var uid := StageReward.current_uid()
	if uid.is_empty():
		_ledger.ask_to_sign_in()
	var week := GameWeek.current()
	var found: Variant = await WeeklyRankBoard.load_top(week)
	var wins := await WeeklyRankBoard.load_own(week, uid)
	if generation != _generation:
		return
	var own: RankLedger.Row = null
	if wins >= 0:
		own = _own_row(0)
		own.wins = wins
	if not found is Array:
		_ledger.show_failure(own)
		return
	var rows: Array[RankLedger.Row] = []
	for data: Dictionary in found:
		var row := RankLedger.Row.new()
		row.rank = rows.size() + 1
		row.name = str(data.get("name", ""))
		row.icon_id = str(data.get("icon", UserProfileLibrary.DEFAULT_ICON_ID))
		row.wins = int(data.get("wins", 0))
		row.mine = not uid.is_empty() and str(data.get("uid", "")) == uid
		if row.mine and own != null:
			own.rank = row.rank
		rows.append(row)
	_ledger.show_rows(rows, own, WEEKLY_EMPTY)


func _paint_prize(shape: PaintedShape) -> void:
	var at := _plan.prize_at
	for row in SandText.paragraph(PRIZE_NOTE, _plan.prize_px, _plan.prize_room):
		SandText.line(shape, row, at, _plan.prize_px, SandPalette.today().ink_soft)
		at.y += _plan.prize_px * PRIZE_LEADING
