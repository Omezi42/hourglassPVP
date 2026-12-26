class_name CardRankedMatchScreen
extends SandScreen
## ランクマッチの待機画面(GameDesign.md 11章・28章)。デッキを決めた直後に開き、`RankedMatchmakingQueue` への参加から
## マッチ成立までをここで完結させる。日の前で砂時計の砂が落ち続け、相手が決まると器が左へ寄って、
## 対局の前の場面(`CardMatchOpening`)へそのままつながる。

signal back_pressed
## 対戦が成立した。`Main._on_ranked_match_found()` がそのまま受け取れる形にしてある。
signal matched(match_id: String, my_side: int, opponent_uid: String)
## 待っている間のCPU戦(GameDesign.md 11章)。`Main` がCPU戦を始める。
signal cpu_requested
## 「ほかの画面を見る」(GameDesign.md 11章)。キューは残したまま `Main` がホームへ戻す。
signal browse_requested
## 失敗・キャンセルで待機が終わった。`message` は失敗の文言(キャンセルは空)。
signal waiting_ended(message: String)

enum Step { IDLE, WAITING, FOUND, ENDED }

const TITLE := "ランクマッチ"
const BROWSE := "ほかの画面を見る"
const WAITING := "マッチング中"
const CPU := "CPUと対戦する"
const CPU_NOTE := "相手が見つかるまでの間に1局"
const STOP := "待つのをやめる"
const AGAIN := "再度マッチング"
const AGAIN_NOTE := "同じデッキで相手を探す"
const DECK := "使用デッキ"
## 印にカーソルを乗せたときだけ出す説明(GameDesign.md 11章)。
const ANNOUNCE_NOTE := "公式Discordサーバーへ「対戦相手をさがしている人がいる」と通知を送りました"
const FAILED := "通信に失敗しました"
const FAILED_HINT := "もう一度お試しください"
const NEWER_VERSION := "新しい版が公開されています。再読み込みしてください"
const OLDER_FOE := "相手が古い版で待っています"
const UNSYNCED := "対戦相手との同期に失敗しました"

const BADGE_GAP := 16.0
## 縦で、字の入口を指で押せる高さまで広げる。
const PORTRAIT_REACH := Vector2(12.0, 26.0)
const LINE_LEADING := 1.4
const ENDED_LEADING := 1.3
const CLEAR_SECONDS := 0.2
const PLANK_SINK := 130.0

## 待っている間のCPU戦のキュー。`WaitingCpuMatch` がCPU戦の印を立て、相手の知らせを受ける。
var queue: MatchmakingQueue:
	get:
		return _queue if is_instance_valid(_queue) else null

## 待機を始めた時点のデッキの複製。待機中に編集・保存しても、この対局には反映しない(GameDesign.md 11章)。
var deck: Array = []
## 待機を始めた時刻(`Time.get_ticks_msec()`)。待機の帯が経過時間を数える。
var started_msec := 0

var _queue: RankedMatchmakingQueue
var _wait_funnel := RankedWaitFunnel.new(self)
var _step := Step.IDLE
## 何度目の待機か。通信の返事が、やめた待機や前の待機のものなら捨てる。
var _round := 0
## 自分を除く待機人数。読めていないときは負。
var _others := -1
## 版の違う相手しかいないときの1行(掴まないだけで、待つのは続ける)。
var _version_note := ""
var _deck_name := ""
var _message := ""
var _hint := ""
## 見つかったときに止めた経過秒。待っているあいだは、描いた秒。
var _seconds := 0
var _standing: RankStanding
var _plan: Plan
var _vessel := WaitingVessel.new()
var _planks := Control.new()
var _cpu := SandSlab.make(CPU, Vector2.ZERO, 1, SandSlab.Kind.MAIN)
var _stop_slab := SandSlab.make(STOP, Vector2.ZERO, 1, SandSlab.Kind.SIDE)
var _stop_word := SandWord.make(STOP, SandWord.On.SAND)
## 失敗で終わったときの、ただ1つの板。
var _again := SandSlab.make(AGAIN, Vector2.ZERO, 1, SandSlab.Kind.MAIN)
var _back := SandWord.make_back(TITLE)
var _browse := SandWord.make(BROWSE, SandWord.On.NIGHT)
var _sky := PaintedShape.new(_paint_sky)
var _clock := PaintedShape.new(_paint_clock)
var _ground := PaintedShape.new(_paint_ground)
var _headline := PaintedShape.new(_paint_headline)
var _badge := StatusBadge.new()
var _ceremony := CardSeasonCeremonyPanel.new()
var _poll := Timer.new()
var _tween: Tween


## 横と縦の座標の組。字の位置は足元の線。
class Plan:
	extends RefCounted
	var foot := Vector2(640.0, 495.0)
	var tall := 420.0
	var align := HORIZONTAL_ALIGNMENT_LEFT
	var title_at := Vector2(56.0, 208.0)
	var title_px := 44
	var ended_px := 32
	var clock_at := Vector2(56.0, 296.0)
	var clock_px := 80
	var line_at := Vector2(58.0, 340.0)
	var line_px := 18
	var room := 340.0
	var medal := Vector3(958.0, 262.0, 34.0)
	var tier_at := Vector2(1010.0, 256.0)
	var tier_px := 32
	var next_px := 17
	var next_drop := 32.0
	var main := Rect2(44.0, 500.0, 900.0, 98.0)
	var main_px := 52
	var note_px := 18
	var stop := Rect2(958.0, 500.0, 278.0, 98.0)
	var stop_px := 23
	var deck_at := Vector2(56.0, 664.0)
	var deck_px := Vector2i(17, 27)
	var back_at := Vector2(56.0, 60.0)
	var back_px := 34
	var browse_at := Vector2(1224.0, 58.0)
	var browse_px := 18


static func _portrait_plan() -> Plan:
	var plan := Plan.new()
	plan.foot = Vector2(360.0, 867.0)
	plan.tall = 566.0
	plan.align = HORIZONTAL_ALIGNMENT_CENTER
	plan.title_at = Vector2(360.0, 172.0)
	plan.title_px = 48
	plan.ended_px = 44
	plan.clock_at = Vector2(360.0, 240.0)
	plan.clock_px = 60
	plan.line_at = Vector2(360.0, 282.0)
	plan.line_px = 24
	plan.room = 640.0
	plan.medal = Vector3(74.0, 1190.0, 38.0)
	plan.tier_at = Vector2(130.0, 1186.0)
	plan.tier_px = 36
	plan.next_px = 22
	plan.next_drop = 36.0
	plan.main = Rect2(24.0, 872.0, 672.0, 128.0)
	plan.main_px = 52
	plan.note_px = 23
	plan.stop = Rect2(684.0, 1196.0, 0.0, 0.0)
	plan.stop_px = 28
	plan.deck_at = Vector2(36.0, 1092.0)
	plan.deck_px = Vector2i(22, 30)
	plan.back_at = Vector2(30.0, 80.0)
	plan.back_px = 44
	plan.browse_at = Vector2(692.0, 76.0)
	plan.browse_px = 24
	return plan


func _init() -> void:
	super("wait")
	visible = false
	_planks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	middle.add_child(_vessel)
	middle.add_child(_planks)
	_cpu.note = CPU_NOTE
	_planks.add_child(_cpu)
	_planks.add_child(_stop_slab)
	_again.note = AGAIN_NOTE
	_planks.add_child(_again)
	for part: CanvasItem in [_sky, _clock, _ground, _headline, _badge, _back, _browse, _stop_word]:
		face.add_child(part)
	# 表彰式はほかの部品より手前へ描くため、最後の子にする。
	add_child(_ceremony)
	_poll.wait_time = RankedMatchmakingQueue.WAITING_POLL_SECONDS
	_poll.timeout.connect(_refresh_others)
	add_child(_poll)


func _ready() -> void:
	_cpu.pressed.connect(_on_cpu_pressed)
	_stop_slab.pressed.connect(_on_back_pressed)
	_stop_word.pressed.connect(_on_back_pressed)
	_again.pressed.connect(_enter_queue)
	_back.pressed.connect(_on_back_pressed)
	_browse.pressed.connect(browse_requested.emit)
	EscClose.attach(self, _on_back_pressed)
	visibility_changed.connect(_on_visibility_changed)
	apply_orientation(ScreenOrientation.is_portrait())


func _process(_delta: float) -> void:
	if _step == Step.WAITING and _seconds != RankedWaitLine.elapsed_seconds(started_msec):
		_seconds = RankedWaitLine.elapsed_seconds(started_msec)
		_clock.repaint()


func apply_orientation(to_portrait: bool) -> void:
	super(to_portrait)
	if _step == Step.FOUND:
		_show_found(true)


func _compose() -> void:
	if not is_node_ready():
		return
	_plan = _portrait_plan() if portrait else Plan.new()
	_back.place(_plan.back_at, _plan.back_px)
	var right := HORIZONTAL_ALIGNMENT_RIGHT
	var reach := PORTRAIT_REACH if portrait else SandWord.REACH
	_browse.place(_plan.browse_at, _plan.browse_px, right, reach)
	_place_slab(_cpu, _plan.main, _plan.main_px)
	_place_slab(_again, _plan.main if portrait else _plan.main.merge(_plan.stop), _plan.main_px)
	for slab: SandSlab in [_cpu, _again]:
		slab.note_font = _plan.note_px
		slab.note_below = portrait
	_place_slab(_stop_slab, _plan.stop, _plan.stop_px)
	_stop_word.place(_plan.stop.position, _plan.stop_px, right, PORTRAIT_REACH)
	_badge.fit(portrait)
	if _step != Step.FOUND:
		_vessel.stand(_plan.foot, _plan.tall)
	_refresh()


static func _place_slab(slab: SandSlab, area: Rect2, px: int) -> void:
	slab.position = area.position
	slab.custom_minimum_size = area.size
	slab.size = area.size
	slab.font_size = px


## いまの段(`_step`)に合わせて、押せるものと字を出し直す。
func _refresh() -> void:
	var waits := _step == Step.WAITING
	var ended := _step == Step.ENDED
	_planks.visible = waits or ended
	_again.visible = ended
	_cpu.visible = not ended
	_stop_slab.visible = not portrait and not ended
	_stop_word.visible = waits and portrait
	_browse.visible = waits
	_browse.disabled = queue == null
	_back.visible = _step != Step.FOUND
	_sky.visible = _step != Step.FOUND
	_ground.visible = waits or ended
	_clock.visible = waits
	_headline.visible = _step == Step.FOUND
	_vessel.run(waits)
	for shape: PaintedShape in [_sky, _clock, _ground, _headline]:
		shape.repaint()
	_place_badge()


## 待っているあいだの物を、薄れたままにせず元へ戻す。
func _lay_out() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_planks.position = Vector2.ZERO
	for part: CanvasItem in [_planks, _sky, _clock, _ground, _headline]:
		part.modulate.a = 1.0
	_vessel.stand(_plan.foot, _plan.tall)


# --- 待機 ----------------------------------------------------------------


## デッキを決めたところから開く。
func begin_match() -> void:
	if _step == Step.WAITING or _step == Step.FOUND:
		return
	deck = CardDeckSave.selected_deck().duplicate()
	_deck_name = _selected_name()
	await _enter_queue()


## シーズンを確認してからキューへ参加する。失敗のあとの「再度マッチング」は、デッキを選び直さずここから始める。
func _enter_queue() -> void:
	_round += 1
	var mine := _round
	started_msec = Time.get_ticks_msec()
	_seconds = 0
	_others = -1
	_version_note = ""
	_standing = RankStanding.current()
	_badge.clear_note()
	_cpu.disabled = true
	_step = Step.WAITING
	_lay_out()
	_refresh()
	var signed_in := await NetSession.sign_in()
	if not _still(mine):
		return
	if not signed_in:
		_fail(FAILED, FAILED_HINT)
		return
	var season := await RankProgress.ensure_current_season(NetSession.client, NetSession.auth.uid)
	if not _still(mine):
		return
	_standing = RankStanding.current()
	if bool(season.get("transitioned", false)):
		_ceremony.open(season)
	_queue = RankedMatchmakingQueue.new(NetSession.client, NetSession.auth)
	add_child(_queue)
	_queue.matched.connect(_on_matched)
	_queue.failed.connect(_fail)
	_queue.version_mismatch.connect(_on_version_mismatch)
	_queue.announce_result.connect(_on_announce_result)
	_queue.join()
	_poll.start()
	_refresh_others()
	_refresh_busy_hours()
	_wait_funnel.begin()
	_cpu.disabled = false
	_refresh()


func _still(waiting_round: int) -> bool:
	return waiting_round == _round and _step == Step.WAITING


static func _selected_name() -> String:
	var decks := CardDeckSave.list_decks()
	var index := CardDeckSave.selected_index()
	return str(decks[index].get("name", "")) if index >= 0 and index < decks.size() else ""


## キューに入って相手を待っている(他の画面にいる間も真)。
func is_waiting() -> bool:
	return _step == Step.WAITING and queue != null


## 待機の帯の「やめる」。待機画面の外からキャンセルする。
func cancel_waiting() -> void:
	if is_waiting():
		_cancel()


## 待っている間のCPU戦から戻ってきた。キューは残したまま、通常の待機に復帰する。
## 待機が既に失敗で終わっていれば(`_queue` が無い)、その文言のまま何もしない。
func resume_waiting() -> void:
	if queue == null:
		return
	_queue.set_cpu_playing(false)
	_cpu.disabled = false


## 対局から戻ってきたときに、成立時の状態(キューのノード)を解く。
func reset_after_match() -> void:
	_end(Step.IDLE)


func _end(step: Step, message := "", hint := "") -> void:
	_step = step
	_message = message
	_hint = hint
	_poll.stop()
	_badge.clear_note()
	if is_instance_valid(_queue):
		_queue.queue_free()
	_queue = null
	_lay_out()
	_refresh()


func _fail(message: String, hint := "") -> void:
	_wait_funnel.end()
	_end(Step.ENDED, message, hint)
	waiting_ended.emit(message if hint.is_empty() else "%s。%s" % [message, hint])


## 押した瞬間に効かせ、後片付け(通信)の完了は待たない(GameDesign.md 11章)。
func _cancel() -> void:
	var leaving := _queue
	_queue = null
	_wait_funnel.end(FunnelService.RANKED_CANCEL)
	_end(Step.IDLE)
	if leaving != null:
		waiting_ended.emit("")
		await leaving.cancel()
		leaving.queue_free()


## 「戻る」と「待つのをやめる」は同じ(待機を取りやめて、前の画面へ)。
func _on_back_pressed() -> void:
	if _step == Step.FOUND:
		return
	if _step == Step.WAITING:
		_cancel()
	back_pressed.emit()


func _on_cpu_pressed() -> void:
	# CPUのデッキを読む間に二度押しされないよう、押したら止めておく。
	_cpu.disabled = true
	_wait_funnel.switched_to_cpu()
	cpu_requested.emit()


func _on_version_mismatch(newer_exists: bool) -> void:
	_version_note = NEWER_VERSION if newer_exists else OLDER_FOE
	_clock.repaint()


func _on_announce_result(ok: bool) -> void:
	if ok:
		_badge.show_note(ANNOUNCE_NOTE)
		_place_badge()


## 待機人数を読む。待機画面が見えている間だけ読み、CPU戦などで隠れている間は読まない。
func _refresh_others() -> void:
	if not is_waiting() or not is_visible_in_tree():
		return
	var count := await RankedMatchmakingQueue.count_waiting(NetSession.client, NetSession.auth.uid)
	if is_waiting():
		_others = count
		_clock.repaint()


## 人が多い時間帯は起動中に1度だけ読む。
func _refresh_busy_hours() -> void:
	await RankedBusyHours.fetch(NetSession.client)
	_clock.repaint()


func _on_visibility_changed() -> void:
	if is_visible_in_tree():
		_refresh_others()


# --- 相手が決まる ----------------------------------------------------------


## 自分のuidがplayer_a/player_bのどちらとも一致しない場合はやり直させる
## (Architecture.md 6.1節)。
func _on_matched(match_id: String, opponent_uid: String) -> void:
	_wait_funnel.end(FunnelService.RANKED_MATCHED)
	_poll.stop()
	_step = Step.FOUND
	_planks.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_DISABLED
	var match_doc: Dictionary = await NetSession.client.get_document("matches/%s" % match_id)
	_planks.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED
	var sides := {
		match_doc.get("player_a", ""): MatchState.Side.A,
		match_doc.get("player_b", ""): MatchState.Side.B,
	}
	if not sides.has(NetSession.auth.uid):
		_fail(UNSYNCED, FAILED_HINT)
		return
	# 他の画面にいる間は帯が同じ間を取る(`Main`)ため、ここでは待たない。
	if is_visible_in_tree():
		_show_found(false)
		await get_tree().create_timer(RankedWaitBanner.FOUND_NOTICE_SECONDS).timeout
	matched.emit(match_id, sides[NetSession.auth.uid], opponent_uid)


## 板が砂へ沈み、器が左へ寄って、対局の前の場面と同じ姿になる。
func _show_found(at_once: bool) -> void:
	var spot := MeetingSpot.of(portrait)
	_refresh()
	_vessel.meet(spot, at_once)
	if at_once:
		SandLand.settle(MeetingSpot.POSE)
		return
	SoundBank.play(SoundBank.Sfx.MATCH_START)
	SandLand.travel(MeetingSpot.POSE, 0)
	_planks.visible = true
	_ground.visible = true
	_headline.modulate.a = 0.0
	_tween = create_tween().set_parallel()
	_tween.tween_property(_headline, "modulate:a", 1.0, UiPalette.DUR_SHOW)
	_tween.tween_property(_ground, "modulate:a", 0.0, CLEAR_SECONDS)
	_tween.tween_property(_planks, "position:y", PLANK_SINK, CLEAR_SECONDS).set_ease(Tween.EASE_IN)
	_tween.tween_callback(_planks.hide).set_delay(CLEAR_SECONDS)


# --- 描く ----------------------------------------------------------------


## 空の字。待っているあいだは見出しと段位、終わったときはそのわけ。
func _paint_sky(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	if _step == Step.ENDED:
		_paint_ended(shape, palette)
		return
	if _step != Step.WAITING:
		return
	SandText.title(shape, WAITING, _plan.title_at, _plan.title_px, palette.text, 1.0, _plan.align)
	if not portrait:
		_paint_standing(shape, palette.text, palette.soft)


func _paint_ended(shape: PaintedShape, palette: SandPalette) -> void:
	var at := _plan.title_at
	var px := _plan.ended_px
	for row in SandText.paragraph(_message, px, _plan.room):
		SandText.title(shape, row, at, px, palette.text, 0.0, _plan.align)
		at.y += px * ENDED_LEADING
	SandText.line(shape, _hint, at, _plan.line_px, palette.soft, _plan.align)


## 経過時間と、待っている人のこと。
func _paint_clock(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var time := RankedWaitLine.clock(_seconds)
	SandText.line(shape, time, _plan.clock_at, _plan.clock_px, palette.accent, _plan.align)
	var note := _version_note
	if note.is_empty():
		note = RankedWaitLine.company(_others, RankedBusyHours.text())
	var at := _plan.line_at
	for row in SandText.paragraph(note, _plan.line_px, _plan.room):
		SandText.line(shape, row, at, _plan.line_px, palette.soft, _plan.align)
		at.y += _plan.line_px * LINE_LEADING


func _paint_ground(shape: PaintedShape) -> void:
	var palette := SandPalette.today()
	var at := _plan.deck_at
	var wide := SandText.line(shape, DECK, at, _plan.deck_px.x, palette.ink_soft)
	at.x += wide + _plan.deck_px.x
	var room := size.x - at.x - _plan.deck_at.x
	SandText.line(
		shape, _deck_name, at, _plan.deck_px.y, palette.ink, HORIZONTAL_ALIGNMENT_LEFT, room
	)
	if portrait:
		_paint_standing(shape, palette.ink, palette.ink_soft)


func _paint_standing(shape: PaintedShape, strong: Color, quiet: Color) -> void:
	if _standing == null:
		return
	var medal := Vector2(_plan.medal.x, _plan.medal.y)
	var font := UiFonts.display_font(TextGlyphs.ui_font())
	RankMedal.draw_medal(shape, medal, _plan.medal.z, _standing.tier, font)
	SandText.title(shape, _standing.label(), _plan.tier_at, _plan.tier_px, strong)
	var at := _plan.tier_at + Vector2(1.0, _plan.next_drop)
	SandText.line(shape, _standing.next_line(), at, _plan.next_px, quiet)


func _paint_headline(shape: PaintedShape) -> void:
	MeetingSpot.of(portrait).write_headline(shape)


## 募集を知らせた印は、見出しのすぐ右へ。
func _place_badge() -> void:
	if _step != Step.WAITING:
		_badge.hide()
	if _plan == null:
		return
	var wide := SandText.title_width(WAITING, _plan.title_px, 1.0)
	var right := _plan.title_at.x + wide * (0.5 if portrait else 1.0)
	var middle := _plan.title_at.y - _plan.title_px * SandWord.BASELINE
	_badge.position = Vector2(right + BADGE_GAP, middle - _badge.size.y * 0.5)
