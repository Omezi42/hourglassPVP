class_name CardMatchLog
extends Control
## 対局ログ(GameDesign.md 9章「結果とログ」)。`MatchState` のシグナルを購読して1件ずつ控え、
## 「ログ」ボタンで画面いっぱいに開く。
##
## 控えるのは、対局中の実況が出す1行の文と、読み返す画面が並べるための値(カード・側・HPの増減・
## 反転したあとの値)の両方。**同じ1件から出す**ので、実況と読み返す中身が食い違わない。
## 画面は文から読み取らない(`CardMatchLogMoves` が組み直し、`CardMatchLogBlock` が1ターンずつ描く)。

## 1件を控えた。**画面上の実況はこれを購読して同じ文を出す**。
## `kind` は "turn" / "play" / "cast" / "flip" / "flip_right" / "attack" / "death" /
## "damage" / "heal" / "time_up" / "end" / "note"(山札の公開)。
signal recorded(line: String, kind: String, side: int, slot: int)

const TITLE := "対局ログ"
const TITLE_TRACKING := 2.0
const HP_GAP := 8.0
const HP_SIDE_GAP := 26.0
const HP_TO_CLOSE := 32.0
## 一覧を送ったとき、砂が見出しの下へくぐって見えるための影の深さ。
const EDGE := 16.0
const EDGE_ALPHA := 0.75
## 閉じる板の、見出しの足元の線から上に出る割合。
const CLOSE_RISE := 0.72
const TIME_UP := "時間切れ"
const DRAW := "引き分け"
const DRAW_REASON := "手数の上限に達した"
const MAX_ENTRIES := 600

var reader: CardMatchReader

## 1件ずつ {line, kind, side, owner(手番の側), turn(ターン番号。開始前は0), cards(関わったカード。攻撃は攻めた側が先),
## ending(ターンの終わりに砂が落ちて起きた)} と、種別ごとの値。
## damage・heal は {amount, left(残り)}、反転は {attack, health}、time_up・end は {heading, reason}。
var _entries: Array[Dictionary] = []
var _turn_number := 0
var _owner := -1
var _ending := false
var _state: MatchState
var _side_labels := {MatchState.Side.A: "先手", MatchState.Side.B: "後手"}
## 先頭が明るい砂の側。視点の無い対局は先手にする。
var _sides_in_order: Array = [MatchState.Side.A, MatchState.Side.B]
var _last_hp := {}
var _look := CardMatchLogLook.of(false)
var _backdrop: ColorRect
var _strata: SandStrata
var _scroll: ScrollContainer
var _list: Control
var _title: SandLine
var _hp: SandLine
var _close: SandSlab
var _edge: PaintedShape
## 札を出している器。
var _reading: CardMatchLogCell


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# **`set_anchors_preset()` は使わない**(Architecture.md 4章)。コードで生成した直後の
	# サイズ0のノードへ使うと0のまま固定され、地が盤面を覆わずクリックも止められない。
	_build()
	EscClose.attach(self, set_open.bind(false))


## 向きに合わせて組み直す(`CardMatchArrange`)。
func apply_layout(layout: CardMatchLayout) -> void:
	_look = CardMatchLogLook.of(layout.portrait)
	size = _look.screen
	_backdrop.size = size
	_title.position = Vector2(_look.left, _look.head_base)
	_title.write([SandLine.title(TITLE, _look.title_px, SandPalette.today().text, TITLE_TRACKING)])
	_close.font_size = _look.close_px
	_close.custom_minimum_size = _look.close_size
	_close.size = _look.close_size
	_close.reach = Vector2(0.0, _look.close_reach)
	var close_top := _look.head_base - _look.close_size.y * CLOSE_RISE
	_close.position = Vector2(_look.right - _look.close_size.x, close_top)
	_hp.position = Vector2(_close.position.x - HP_TO_CLOSE, _look.head_base)
	# いちばん上の層の尾根が切れないよう、そのぶん上から始める。
	_scroll.position = Vector2(0.0, _look.head - _ridge())
	_scroll.size = size - _scroll.position
	SandScroll.dress(_scroll, _look.grow)
	_edge.position = _scroll.position
	_edge.repaint()
	if visible:
		_rebuild()


## 自分が固定される対局(CPU戦・オンライン)では「あなた/相手」で書く。
func set_perspective(my_side: int) -> void:
	var foe := MatchState.other_side(my_side)
	_side_labels = {my_side: "あなた", foe: "相手"}
	_sides_in_order = [my_side, foe]


func watch(state: MatchState) -> void:
	_state = state
	adopt_hp()
	state.turn_started.connect(_on_turn_started)
	state.unit_played.connect(_on_unit_played)
	state.spell_cast.connect(_on_spell_cast)
	state.deck_revealed.connect(_on_deck_revealed)
	state.unit_flipped.connect(_on_unit_flipped)
	state.flip_right_used.connect(_on_flip_right_used)
	state.attack_performed.connect(_on_attack)
	state.unit_destroyed.connect(_on_unit_destroyed)
	state.hp_changed.connect(_on_hp_changed)
	state.turn_forfeited.connect(_on_turn_forfeited)
	state.match_ended.connect(_on_match_ended)
	# ここから次の手番までに起きたことは、最後の1手のせいではない。
	state.unit_ticked.connect(func(_side: int, _slot: int) -> void: _ending = true)
	state.fatigue_damage.connect(func(_side: int, _amount: int) -> void: _ending = true)
	state.trigger_fired.connect(_on_trigger_fired)


## いまの体力を始まりの値として覚え直す(始まってから体力を書き換える対局が呼ぶ。`CardMatchReset.adopt_hp()`)。
func adopt_hp() -> void:
	_last_hp = {
		MatchState.Side.A: _state.hp[MatchState.Side.A],
		MatchState.Side.B: _state.hp[MatchState.Side.B]
	}


## 前の対局の記録を捨てる。対局をまたいでログが積み重なるのを防ぐ。
## 購読していた `MatchState` は対局のたびに作り直されるため、参照も落とす。
func clear() -> void:
	_entries = []
	_turn_number = 0
	_owner = -1
	_ending = false
	_state = null
	_last_hp = {}
	if visible:
		_rebuild()


func set_open(open: bool) -> void:
	_stop_reading()
	if not open:
		ModalMotion.hide(self, null)
		return
	_rebuild()
	_scroll.scroll_vertical = 0
	ModalMotion.show(self, null)


func lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for entry in _entries:
		out.append(entry["line"])
	return out


# --- 記録 ---------------------------------------------------------------


## 種別と場所、読み返す画面が並べるための値(`facts`)を添えて積む。
func _append(
	line: String, kind: String, side: int, slot: int, cards: Array = [], facts := {}
) -> void:
	if kind == "turn":
		_turn_number += 1
		_owner = side
		_ending = false
	var entry := {
		"line": line,
		"kind": kind,
		"side": side,
		"owner": _owner,
		"turn": _turn_number,
		"cards": cards,
		"ending": _ending,
	}
	entry.merge(facts)
	_entries.append(entry)
	if _entries.size() > MAX_ENTRIES:
		_entries.remove_at(0)
	if visible:
		_rebuild()
	recorded.emit(line, kind, side, slot)


func _name_of(side: int) -> String:
	return _side_labels.get(side, "?")


func _unit_name(side: int, slot: int) -> String:
	var unit: CardInstance = _state.board[side][slot]
	return "「%s」" % unit.data.display_name if unit != null else "砂時計"


func _unit_cards(side: int, slot: int) -> Array:
	var unit: CardInstance = _state.board[side][slot]
	return [unit.data] if unit != null else []


func _on_trigger_fired(_side: int, trigger: int) -> void:
	if trigger == CardEnums.Trigger.ON_TURN_END:
		_ending = true


func _on_turn_started(side: int) -> void:
	_append("── %sのターン ──" % _name_of(side), "turn", side, -1)


func _on_unit_played(side: int, slot: int) -> void:
	_append(
		"%sが%sを出した" % [_name_of(side), _unit_name(side, slot)],
		"play",
		side,
		slot,
		_unit_cards(side, slot)
	)


## 砂術は盤面へ出ないため枠を持たない(GameDesign.md 6章)。スポットライトを当てる先が無いので slot は -1 にする。
func _on_spell_cast(side: int, card: CardData) -> void:
	_append("%sが「%s」を使った" % [_name_of(side), card.display_name], "cast", side, -1, [card])


## 山札の一番上の公開(ルーン・未来視。GameDesign.md 6章)。相手にも見えるよう、公開した札の名前を残す。
func _on_deck_revealed(side: int, card: CardData) -> void:
	_append("%sが山札の一番上を公開(「%s」)" % [_name_of(side), card.display_name], "note", side, -1, [card])


func _on_unit_flipped(side: int, slot: int) -> void:
	var unit: CardInstance = _state.board[side][slot]
	_append(
		(
			"%sが%sを反転(体力%d / 攻撃力%d)"
			% [_name_of(side), _unit_name(side, slot), unit.health, unit.attack]
		),
		"flip",
		side,
		slot,
		[unit.data],
		{"attack": unit.attack, "health": unit.health}
	)


## 反転権(GameDesign.md 2章)。誰が使ったかと、誰の駒を反転させたかを分けて書く
## (自分の駒に使った場合は持ち主を重ねて言わない)。
func _on_flip_right_used(actor_side: int, target_side: int, slot: int) -> void:
	var unit: CardInstance = _state.board[target_side][slot]
	var name := _unit_name(target_side, slot)
	var described := name if actor_side == target_side else "%sの%s" % [_name_of(target_side), name]
	_append(
		"%sが反転権で%sを反転(体力%d / 攻撃力%d)" % [_name_of(actor_side), described, unit.health, unit.attack],
		"flip_right",
		target_side,
		slot,
		[unit.data],
		{"attack": unit.attack, "health": unit.health}
	)


func _on_attack(side: int, slot: int, target_slot: int) -> void:
	var attacker := _unit_name(side, slot)
	if target_slot < 0:
		_append(
			"%sの%sが%sへ攻撃" % [_name_of(side), attacker, _name_of(MatchState.other_side(side))],
			"attack",
			side,
			slot,
			_unit_cards(side, slot)
		)
		return
	var foe := MatchState.other_side(side)
	_append(
		"%sの%sが%sの%sを攻撃" % [_name_of(side), attacker, _name_of(foe), _unit_name(foe, target_slot)],
		"attack",
		side,
		slot,
		_unit_cards(side, slot) + _unit_cards(foe, target_slot)
	)


func _on_unit_destroyed(side: int, _slot: int, card: CardData) -> void:
	_append("%sの「%s」が砕けた" % [_name_of(side), card.display_name], "death", side, -1, [card])


func _on_hp_changed(side: int, new_hp: int) -> void:
	var previous: int = _last_hp.get(side, new_hp)
	_last_hp[side] = new_hp
	var delta := new_hp - previous
	if delta == 0:
		return
	var facts := {"amount": absi(delta), "left": new_hp}
	if delta < 0:
		var hurt := "%sに%dダメージ(残りHP%d)" % [_name_of(side), -delta, new_hp]
		_append(hurt, "damage", side, -1, [], facts)
		return
	var healed := "%sがHPを%d回復(残りHP%d)" % [_name_of(side), delta, new_hp]
	_append(healed, "heal", side, -1, [], facts)


## 持ち時間切れは敗北ではなく手番の強制終了(GameDesign.md 5章)。何回目かを併せて出す。
## 次の手番が短くなること・連続で負けになることが、ログだけを追っても分かるようにする。
func _on_turn_forfeited(side: int, count: int) -> void:
	# 盤面には何も起きないため、**相手の時間切れは実況に出さないと読み取れない**
	# (何もせず手番が戻ってきたようにしか見えない)。種別を添えて積む。
	var limit := MatchState.TURN_FORFEIT_LIMIT
	_append(
		"%sが持ち時間切れでターンを終了(%d回目 / %d回で敗北)" % [_name_of(side), count, limit],
		"time_up",
		side,
		-1,
		[],
		{"heading": TIME_UP, "reason": "%d回目。%d回で敗北" % [count, limit]}
	)


func _on_match_ended(winner: int) -> void:
	if winner < 0:
		var facts := {"heading": DRAW, "reason": DRAW_REASON}
		_append("%s(%s)" % [DRAW, DRAW_REASON], "end", -1, -1, [], facts)
		return
	var heading := "%sの勝利" % _name_of(winner)
	_append(
		"%s(%s)" % [heading, reason_text(_state, winner)],
		"end",
		winner,
		-1,
		[],
		{"heading": heading, "reason": _loser_text(winner)}
	)


## 決着の要因を、負けた側を主にして書く(「相手のHPが0」)。
func _loser_text(winner: int) -> String:
	var loser := _name_of(MatchState.other_side(winner))
	var reason := reason_text(_state, winner)
	match _state.end_reason:
		MatchState.EndReason.HP_DEPLETED:
			return ("疲労で%sのHPが0" if _state.finished_by_fatigue else "%sのHPが0") % loser
		MatchState.EndReason.SPECIAL_WIN:
			return reason
	return "%sの%s" % [loser, reason]


## 決着の要因を1行で表す(GameDesign.md 5章)。結果パネルとログで共有する。
static func reason_text(state: MatchState, winner: int) -> String:
	var loser := MatchState.other_side(winner)
	match state.end_reason:
		MatchState.EndReason.SURRENDER:
			return "投了"
		MatchState.EndReason.TIMEOUT:
			return "持ち時間切れ"
		MatchState.EndReason.HP_DEPLETED:
			return "疲労でHPが0" if state.finished_by_fatigue else "HPが0"
		MatchState.EndReason.SPECIAL_WIN:
			return "特殊勝利"
	return "引き分け" if loser == winner else ""


# --- 表示 ---------------------------------------------------------------


func _build() -> void:
	_backdrop = ColorRect.new()
	_backdrop.color = SandPalette.today().ink
	_backdrop.gui_input.connect(_on_blank_input)
	add_child(_backdrop)
	_strata = SandStrata.new()
	add_child(_strata)
	_title = SandLine.new()
	add_child(_title)
	_hp = SandLine.new()
	_hp.align = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_hp)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_scroll)
	_scroll.get_v_scroll_bar().value_changed.connect(_on_scrolled)
	add_child(_scroll)
	_list = Control.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.gui_input.connect(_on_blank_input)
	_scroll.add_child(_list)
	_edge = PaintedShape.new(_paint_edge)
	_edge.visible = false
	add_child(_edge)

	_close = SandSlab.make("閉じる", _look.close_size, _look.close_px)
	_close.pressed.connect(set_open.bind(false))
	add_child(_close)


func _on_scrolled(value: float) -> void:
	_edge.visible = value > 0.0
	_stop_reading()


func _paint_edge(shape: PaintedShape) -> void:
	var ink := SandPalette.today().ink
	var area := Rect2(0.0, 0.0, size.x, EDGE * _look.grow)
	var points := PackedVector2Array(
		[area.position, Vector2(area.end.x, 0.0), area.end, Vector2(0.0, area.end.y)]
	)
	var stops := [[0.0, Color(ink, EDGE_ALPHA)], [1.0, Color(ink, 0.0)]]
	UiKit.vgrad(shape.get_canvas_item(), points, stops)


func _ridge() -> float:
	return SandStrata.RIDGE * _look.grow


## 新しいターンが上に来るように積み直す。いちばん古い層は、余った高さを底まで埋める。
func _rebuild() -> void:
	_stop_reading()
	for block: Node in _list.get_children():
		_list.remove_child(block)
		block.queue_free()
	_write_hp()
	_strata.prepare(Vector2(_look.screen.x, _look.screen.y - _look.head), _look.grow)
	var turns := CardMatchLogMoves.turns(_entries)
	var y := _ridge()
	for i in range(turns.size() - 1, -1, -1):
		var room := _scroll.size.y - y if i == 0 else 0.0
		var block := CardMatchLogBlock.new(
			turns[i], _side_labels, _sides_in_order, _look, _strata, i == turns.size() - 1, room
		)
		block.position.y = y
		for cell in block.cells:
			cell.hovered.connect(_on_hovered)
			cell.left.connect(_on_left)
			cell.tapped.connect(_on_tapped)
		_list.add_child(block)
		y += block.size.y
	_list.custom_minimum_size.y = y


func _write_hp() -> void:
	var palette := SandPalette.today()
	var pieces: Array[SandLine.Piece] = []
	for side: int in _sides_in_order:
		if not _last_hp.has(side):
			continue
		var before := 0.0 if pieces.is_empty() else HP_SIDE_GAP
		pieces.append(SandLine.piece(_name_of(side), _look.hp_name_px, palette.soft, before))
		pieces.append(SandLine.piece(str(_last_hp[side]), _look.hp_px, palette.text, HP_GAP))
	_hp.write(pieces)


# --- 札を読む -------------------------------------------------------------


func _read(cell: CardMatchLogCell) -> void:
	_reading = cell
	reader.show_card(cell.cell.card, true)


func _stop_reading() -> void:
	if _reading == null:
		return
	_reading = null
	reader.hide_now()


func _on_hovered(cell: CardMatchLogCell) -> void:
	if cell != _reading:
		_read(cell)


func _on_left(cell: CardMatchLogCell) -> void:
	if cell == _reading:
		_reading = null
		reader.leave()


## 同じ器の2度押しで消す(GameDesign.md 9章「タッチでの操作」)。
func _on_tapped(cell: CardMatchLogCell) -> void:
	if cell == _reading:
		_stop_reading()
	else:
		_read(cell)


## 器の無い所を押した。
func _on_blank_input(event: InputEvent) -> void:
	if ClickArea.is_primary_click(event):
		_stop_reading()
