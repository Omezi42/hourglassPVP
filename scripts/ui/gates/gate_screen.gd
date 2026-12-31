class_name GateScreen
extends ChallengeScreen
## 関門の画面(GameDesign.md 27章「関門の画面」)。稜線に関門11と主4の器が並び、選んだ相手に1局挑む。

const TITLE := "関門"
const COUNT := "越えた関門 %d / %d   主 %d / %d"
const NEXT_BOSS := "あと%dつ越えると %sが現れる"
const NEXT_CARD := "あと%dつ越えると %sが手に入る"
const HIDDEN_RULE := "関門をあと%dつ越えると現れる"
const PRIZE := "越えると 砂金 %d"
const DONE := "越えた"
const BOSS_DONE := "倒した"

var _field: GateField
var _gate: SoloGateData
var _level := SoloChallenge.Level.BEGINNER
## 画面に出してある進み具合(関門・主のid → 灯した粒の数)。越えて戻ったときに、ここからの差を見せる。
var _shown: Dictionary = {}
var _shown_count := 0
## 1度でも画面に出した。タイトルの裏で組んだだけなら、差を見せずにいまの進み具合から始める。
var _was_seen := false
var _uid := ""


func _init() -> void:
	super(GateField.POSE, TITLE)
	name = "GateScreen"
	_field = GateField.new(_view)
	_field.chosen.connect(_on_chosen)
	face.add_child(_field)
	face.move_child(_field, 0)
	_plank.level_picked.connect(_on_level_picked)


## 開くコマに器の絵(部品60枚ほど)をまとめて描くと長く止まるので、前の画面から頼んで、少しずつ描いておく。
static func prepare() -> void:
	for one: Array in _vessels_ahead():
		HourglassForms.request(one[0], one[1])


## `keep_on` が真のあいだだけ、器を1つずつ頼んで描き終わりを待つ(やめた後の動きを、残った絵の仕事で止めないため)。
static func prepare_while(keep_on: Callable) -> void:
	for one: Array in _vessels_ahead():
		for key: String in one[0]:
			if not keep_on.call():
				return
			HourglassForms.request([key], one[1])
			await StillBaker.finish()


## 稜線の器と使うデッキの器を、描く細かさと組にして。
static func _vessels_ahead() -> Array[Array]:
	var gates := SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses()
	var keys := gates.map(func(gate: SoloGateData) -> String: return gate.vessel)
	return [
		[keys, HourglassForms.scale_for(GateStand.BASE)],
		[DeckRow.vessel_keys(), DeckRow.vessel_step(DeckRow.PORTRAIT_TALL)],
	]


func open() -> void:
	var uid := StageReward.current_uid()
	var fresh := not _was_seen or uid != _uid
	_uid = uid
	if fresh:
		_note_progress()
	var last := SoloProgress.last_gate(uid)
	var gate := SoloGateLibrary.find_by_id(last) if not last.is_empty() else null
	_choose(gate if gate != null else SoloGateLibrary.all_gates()[0])
	_field.show_progress(_shown, _shown_count)
	_field.choose(_gate, false)
	if int(_shown.get(_gate.id, 0)) == 0 and SoloProgress.level_of(uid, _gate.id) > 0:
		_field.sink(_gate)
	super()


func opened() -> void:
	_was_seen = true
	_note_progress()
	_field.celebrate(_shown, _shown_count)


func _note_progress() -> void:
	_shown_count = SoloProgress.crossed_count(_uid)
	for gate in SoloGateLibrary.all_gates() + SoloGateLibrary.all_bosses():
		_shown[gate.id] = SoloProgress.level_of(_uid, gate.id)


func _choose(gate: SoloGateData) -> void:
	_gate = gate
	# まだ越えていない、いちばん下の強さから勧める。
	var best := SoloProgress.level_of(_uid, gate.id)
	_level = mini(best + 1, SoloChallenge.Level.EXPERT) as SoloChallenge.Level


func _on_chosen(gate: SoloGateData) -> void:
	_choose(gate)
	SoloProgress.remember_gate(_uid, gate.id)
	_show_challenge()


func _on_level_picked(level: SoloChallenge.Level) -> void:
	_level = level
	_show_challenge()


func _challenge() -> SoloChallenge:
	var made := SoloChallenge.at_gate(_gate, _level, CardDeckSave.selected_deck())
	made.gentle = SoloProgress.crossed_count(_uid) == 0
	return made


func _show_challenge() -> void:
	var best := SoloProgress.level_of(_uid, _gate.id)
	var appeared := SoloProgress.is_open(_uid, _gate)
	var rule := _gate.description
	if not appeared:
		rule = HIDDEN_RULE % (_gate.opens_at - SoloProgress.crossed_count(_uid))
	var note := _prize(best) if appeared else ""
	var ready_to_go := _deck_ready()
	if appeared and not ready_to_go:
		note = SHORT_DECK % MatchState.DECK_SIZE
	_plank.show_challenge(_challenge(), rule, best, note)
	_plank.lock(not appeared or not ready_to_go)
	_head.queue_redraw()


func _prize(best: int) -> String:
	if _gate.is_boss():
		return BOSS_DONE if best > 0 else _boss_prize(_uid, SoloRewards.BOSS_GOLD)
	var gold := SoloRewards.gate_gold(best, _level)
	return PRIZE % gold if gold > 0 else DONE


func _head_lines() -> PackedStringArray:
	return progress_lines(_uid)


## 進み具合の1〜2行(選ぶ画面でも使う)。
static func progress_lines(uid: String) -> PackedStringArray:
	var gates := SoloGateLibrary.all_gates().size()
	var bosses := SoloGateLibrary.all_bosses().size()
	var crossed := SoloProgress.crossed_count(uid)
	var rows := PackedStringArray(
		[COUNT % [crossed, gates, SoloProgress.beaten_count(uid), bosses]]
	)
	var next := _next_line(uid, crossed)
	if not next.is_empty():
		rows.append(next)
	return rows


## 次に近いもの1つ(限定カードか主)。同じ数なら、ここでしか知らせないカードを先に出す。
static func _next_line(uid: String, crossed: int) -> String:
	var boss := SoloProgress.next_boss(uid)
	var card := SoloProgress.next_card(uid, SoloRewards.GATES)
	if not card.is_empty() and (boss == null or int(card["gates"]) <= boss.opens_at):
		# 別の端末の記録と合わさって条件に届いているカードは、次に勝ったときに渡る。
		return NEXT_CARD % [maxi(int(card["gates"]) - crossed, 1), SoloRewards.card_name(card)]
	return "" if boss == null else NEXT_BOSS % [boss.opens_at - crossed, boss.display_name]


func _compose() -> void:
	super()
	if not is_node_ready():
		return
	_field.arrange(portrait)
