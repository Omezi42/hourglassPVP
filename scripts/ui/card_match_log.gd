class_name CardMatchLog
extends Control
## 対局ログ(GameDesign.md 9章)。`MatchState` のシグナルを購読して日本語の行を積み、
## 「ログ」ボタンで中央のモーダルとして開く。1ターンは1つの砂の地層で、
## `CardMatchLogBlock` が組む。
##
## 記録と表示を1クラスに持たせているのは、**表示する文言と記録する文言を必ず同じにする**ため。
## 別々に組むと、実況に出る文と後から読み返す文がずれていく。
##
## 表示ではカード名(「」で囲んだ部分)を色分けし、カーソルを乗せると対局中と同じ詳細パネルを出す。
## **行ごとに登場順のカードを控えておき、「」の出現順と対応させる**(名前から引き直すと、
## 同名の別版やトークンを取り違える)。HPの増減も文から読み取らず、数値を行に控える。

## 1行を積んだ。**画面上の実況はこれを購読して同じ文言を出す**
## (実況とログが食い違わないようにするため。GameDesign.md 9章)。
## `kind` は "turn" / "play" / "cast" / "flip" / "flip_right" / "attack" / "death" /
## "damage" / "heal" / "time_up" / "end" / "note"。
signal recorded(line: String, kind: String, side: int, slot: int)

const PANEL_SIZE := Vector2(860, 620)
const TITLE := "対局ログ"
const TITLE_FONT_SIZE := 30
const TITLE_TRACKING := 2.0
const HP_NAME_FONT_SIZE := 16
const HP_VALUE_FONT_SIZE := 26
const HP_GAP := 8.0
const HP_SIDE_GAP := 26.0
const HP_TO_CLOSE := 28.0
const CLOSE_SIZE := Vector2(112, 42)
const CLOSE_FONT_SIZE := 18
## 見出しの行の高さと、字の足元の線。
const HEAD_HEIGHT := 74.0
const HEAD_BASELINE := 44.0
const CLOSE_TOP := 12.0
const MAX_ENTRIES := 600

var reader: CardMatchReader

## 1行ずつ {line, kind, side, cards(「」の出現順), turn(ターン番号。開始前は0), amount(HPの増減)}。
var _entries: Array[Dictionary] = []
var _turn_number := 0
var _list: VBoxContainer
var _top: Control
var _scroll: ScrollContainer
var _state: MatchState
var _side_labels := {MatchState.Side.A: "先手", MatchState.Side.B: "後手"}
## 先頭が明るい砂の側。視点の無い対局は先手にする。
var _sides_in_order: Array = [MatchState.Side.A, MatchState.Side.B]
var _last_hp := {}
var _dim: ColorRect
var _panel: Control
var _strata: SandStrata
var _title: SandLine
var _hp: SandLine
var _close: SandSlab
## 縦では中身を大きくする(`apply_layout()`)。
var _scale := 1.0
## タッチでカード名を押して出している詳細のカードと、いまの押下の時点で出ていたカード。
var _tapped_card: CardData
var _press_card: CardData
var _hide_pending := false


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	# **`set_anchors_preset()` は使わない**(Architecture.md 4章)。コードで生成した直後の
	# サイズ0のノードへ使うと0のまま固定され、暗幕が盤面を覆わずクリックも止められない。
	_build()
	EscClose.attach(self, set_open.bind(false))


## 向きに合わせて置き直す(`CardMatchArrange`)。縦は画面をほぼ覆い、文字を大きくする(GameDesign.md 9章)。
func apply_layout(layout: CardMatchLayout) -> void:
	size = layout.screen_size
	_dim.size = layout.screen_size
	_panel.size = layout.log_panel_size
	_panel.position = (layout.screen_size - _panel.size) * 0.5
	_scale = layout.log_scale
	_title.position = Vector2(0.0, HEAD_BASELINE * _scale)
	_title.write(
		[
			SandLine.title(
				TITLE, int(TITLE_FONT_SIZE * _scale), SandPalette.today().text, TITLE_TRACKING
			)
		]
	)
	_close.font_size = int(CLOSE_FONT_SIZE * _scale)
	_close.size = CLOSE_SIZE * _scale
	_close.position = Vector2(_panel.size.x - _close.size.x, CLOSE_TOP * _scale)
	_hp.position = Vector2(_close.position.x - HP_TO_CLOSE * _scale, HEAD_BASELINE * _scale)
	_scroll.position = Vector2(0.0, HEAD_HEIGHT * _scale)
	_scroll.size = _panel.size - _scroll.position
	SandScroll.dress(_scroll, _scale)
	_top.custom_minimum_size.y = SandStrata.RIDGE * _scale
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


## いまの体力を始まりの値として覚え直す(始まってから体力を書き換える対局が呼ぶ。`CardMatchReset.adopt_hp()`)。
func adopt_hp() -> void:
	_last_hp = {
		MatchState.Side.A: _state.hp[MatchState.Side.A],
		MatchState.Side.B: _state.hp[MatchState.Side.B]
	}


## 前の対局の行を捨てる。対局をまたいでログが積み重なるのを防ぐ。
## 購読していた `MatchState` は対局のたびに作り直されるため、参照も落とす。
func clear() -> void:
	_entries = []
	_turn_number = 0
	_state = null
	_last_hp = {}
	if visible:
		_rebuild()


func set_open(open: bool) -> void:
	_tapped_card = null
	if open:
		_rebuild()
		_scroll.scroll_vertical = 0
		ModalMotion.show(self, _panel)
		return
	ModalMotion.hide(self, _panel)
	if reader != null:
		reader.hide_now()


func lines() -> PackedStringArray:
	var out: PackedStringArray = []
	for entry in _entries:
		out.append(entry["line"])
	return out


# --- 記録 ---------------------------------------------------------------


func record(line: String) -> void:
	_append(line, "note", -1, -1)


## 種別と場所を添えて積む。画面上の実況が「どこで起きたか」を知るために要る。
func _append(
	line: String, kind: String, side: int, slot: int, cards: Array = [], amount := 0
) -> void:
	if kind == "turn":
		_turn_number += 1
	_entries.append(
		{
			"line": line,
			"kind": kind,
			"side": side,
			"cards": cards,
			"turn": _turn_number,
			"amount": amount
		}
	)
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


## `_unit_name()` が「」を付けたときだけカードを返す(付けないときに控えると出現順がずれる)。
func _unit_cards(side: int, slot: int) -> Array:
	var unit: CardInstance = _state.board[side][slot]
	return [unit.data] if unit != null else []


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


## 砂術は盤面へ出ないため枠を持たない(GameDesign.md 6章)。スポットライトを当てる
## 先が無いので slot は -1 にする。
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
		_unit_cards(side, slot)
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
		_unit_cards(target_side, slot)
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
	var delta := previous - new_hp
	if delta > 0:
		_append(
			"%sに%dダメージ(残りHP%d)" % [_name_of(side), delta, new_hp], "damage", side, -1, [], delta
		)
	elif delta < 0:
		_append(
			"%sがHPを%d回復(残りHP%d)" % [_name_of(side), -delta, new_hp], "heal", side, -1, [], -delta
		)


## 持ち時間切れは敗北ではなく手番の強制終了(GameDesign.md 5章)。何回目かを併せて出す。
## 次の手番が短くなること・連続で負けになることが、ログだけを追っても分かるようにする。
func _on_turn_forfeited(side: int, count: int) -> void:
	# 盤面には何も起きないため、**相手の時間切れは実況に出さないと読み取れない**
	# (何もせず手番が戻ってきたようにしか見えない)。種別を添えて積む。
	_append(
		"%sが持ち時間切れでターンを終了(%d回目 / %d回で敗北)" % [_name_of(side), count, MatchState.TURN_FORFEIT_LIMIT],
		"time_up",
		side,
		-1
	)


func _on_match_ended(winner: int) -> void:
	if winner < 0:
		_append("引き分け(手数の上限に達した)", "end", -1, -1)
		return
	_append("%sの勝利(%s)" % [_name_of(winner), reason_text(_state, winner)], "end", winner, -1)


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
	_dim = ColorRect.new()
	_dim.color = Color(SandPalette.today().ink, CardMatchLayout.OVERLAY_DIM_ALPHA)
	_dim.mouse_filter = Control.MOUSE_FILTER_STOP
	_dim.gui_input.connect(_on_dim_input)
	add_child(_dim)

	_panel = Control.new()
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_panel)
	_strata = SandStrata.new()
	_panel.add_child(_strata)
	_title = SandLine.new()
	_panel.add_child(_title)
	_hp = SandLine.new()
	_hp.align = HORIZONTAL_ALIGNMENT_RIGHT
	_panel.add_child(_hp)

	_scroll = ScrollContainer.new()
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(_scroll)
	_panel.add_child(_scroll)
	_list = VBoxContainer.new()
	_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_list.add_theme_constant_override("separation", 0)
	_scroll.add_child(_list)
	# いちばん上の層の尾根が切れないための余白。
	_top = Control.new()
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_list.add_child(_top)

	_close = SandSlab.make("閉じる", CLOSE_SIZE, CLOSE_FONT_SIZE)
	_close.pressed.connect(set_open.bind(false))
	_panel.add_child(_close)


func _on_dim_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		set_open(false)


## 新しいターンが上に来るように積み直す。区画の中は起きた順に上から並べる。
## いちばん古い層は、余った高さを底まで埋める。
func _rebuild() -> void:
	for block: Node in _list.get_children():
		if block != _top:
			_list.remove_child(block)
			block.queue_free()
	_write_hp()
	_strata.prepare(_scroll.size, _scale)
	var turns := _turns()
	for i in range(turns.size() - 1, -1, -1):
		var turn: Dictionary = turns[i]
		var block := CardMatchLogBlock.new(
			turn,
			_side_labels,
			turn["side"] == _sides_in_order[0],
			i == turns.size() - 1,
			_strata,
			_scroll.size.x,
			_scale,
			_wire
		)
		if i == 0:
			block.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_list.add_child(block)


## 行をターンの区画へ分ける。最初の手番より前の行は番号0の区画に入れる。
func _turns() -> Array:
	var turns: Array = []
	for entry in _entries:
		if entry["kind"] == "turn":
			turns.append({"number": entry["turn"], "side": entry["side"], "rows": []})
			continue
		if turns.is_empty() or turns[-1]["number"] != entry["turn"]:
			turns.append({"number": entry["turn"], "side": -1, "rows": []})
		turns[-1]["rows"].append(entry)
	return turns


func _write_hp() -> void:
	var palette := SandPalette.today()
	var pieces: Array[SandLine.Piece] = []
	for side: int in _sides_in_order:
		if not _last_hp.has(side):
			continue
		var before := 0.0 if pieces.is_empty() else HP_SIDE_GAP * _scale
		pieces.append(
			SandLine.piece(_name_of(side), int(HP_NAME_FONT_SIZE * _scale), palette.soft, before)
		)
		var left := str(_last_hp[side])
		pieces.append(
			SandLine.piece(left, int(HP_VALUE_FONT_SIZE * _scale), palette.text, HP_GAP * _scale)
		)
	_hp.write(pieces)


## 区画の行のカード名へ、ホバー詳細とタップの操作をつなぐ(`CardMatchLogBlock` から呼ばれる)。
func _wire(label: RichTextLabel, cards: Array) -> void:
	label.meta_hover_started.connect(
		func(meta: Variant) -> void:
			if reader != null and not TouchInput.active:
				reader.show_card(cards[int(meta)], true)
	)
	label.meta_hover_ended.connect(
		func(_meta: Variant) -> void:
			if reader != null and not TouchInput.active:
				reader.leave()
	)
	label.gui_input.connect(_on_line_input)
	label.meta_clicked.connect(func(meta: Variant) -> void: _on_name_tapped(cards[int(meta)]))


## タッチで行を押した。名前以外なら詳細を消す(名前なら直後の `meta_clicked` が取り消す)。
## 押下と `meta_clicked` のどちらが先に届いても同じ結果になるよう、判定は遅延で行う。
func _on_line_input(event: InputEvent) -> void:
	if not TouchInput.active or not ClickArea.is_primary_click(event):
		return
	_press_card = _tapped_card
	_hide_pending = true
	_settle_tap.call_deferred()


## カード名を押した(GameDesign.md 9章「タッチでの操作」)。同じ名前の2度押しで消す。
func _on_name_tapped(card: CardData) -> void:
	if not TouchInput.active or reader == null:
		return
	_hide_pending = false
	if card == _press_card:
		_tapped_card = null
		reader.hide_now()
		return
	_tapped_card = card
	reader.show_card(card, true)


func _settle_tap() -> void:
	if not _hide_pending:
		return
	_hide_pending = false
	_tapped_card = null
	if reader != null:
		reader.hide_now()
