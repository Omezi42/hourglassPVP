class_name CardCpuSettingsPanel
extends SandWindow
## CPU戦の設定の窓(GameDesign.md 13章「CPU戦の設定」/ Architecture.md 8.2節)。強さを選ぶ窓に重ねて開く。
## 選べるものを全部並べて、押して選ぶ。「決める」で覚え、「やめる」は変えた値を捨てる。

const WIDE := 1020.0
## 横の画面での、右の列(練習になる決まり)の幅と列の間。
const RIGHT := 330.0
const COLUMN_GAP := 36.0
const TITLE := "対局の設定"
const CAPTION := 130.0
const GO := "決める"
const CANCEL := "やめる"
const FIRST_NAMES := {
	CpuMatchSettings.First.PLAYER: "先手",
	CpuMatchSettings.First.CPU: "後手",
	CpuMatchSettings.First.RANDOM: "ランダム",
}
const SPEED_NAMES := {
	CpuMatchSettings.Speed.SLOW: "ゆっくり",
	CpuMatchSettings.Speed.NORMAL: "普通",
	CpuMatchSettings.Speed.FAST: "速い",
}
const MULLIGAN := ["なし", "あり"]
const HAND := ["見せない", "見せる"]
const ANY_DECK := "ランダム"
const OWN_DECK := "自分の「%s」"
const ANY_NOTE := "対局のたびに、CPUのデッキから選びます"
const OWN_NOTE := "あなたのデッキを、CPUが使います"
const PRACTICE_NOTE := "HP・マリガン・コイン・手札を変えると練習になり、報酬と戦績には数えません"
const IS_PRACTICE := "練習のため、報酬と戦績には数えません"
const DEFAULT_SUMMARY := "標準のルールで対局します"
const JOIN := "、"

var _settings := CpuMatchSettings.new()
var _deck_note: SandNote
## いま行を足している列と、その幅。
var _column: VBoxContainer
var _broad := 0.0


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	_settings = CpuMatchSettings.load_saved()
	rise()


func _fill() -> void:
	hide_close()
	var box := BoxContainer.new()
	box.vertical = portrait
	box.add_theme_constant_override("separation", px(LINE_GAP) if portrait else int(COLUMN_GAP))
	body.add_child(box)
	_start_column(box, room() if portrait else room() - RIGHT - COLUMN_GAP)
	_add("自分の番", FIRST_NAMES.keys(), FIRST_NAMES.values(), &"first")
	var decks := CpuMatchSettings.foe_deck_keys()
	var names: Array = []
	for key in decks:
		names.append(_deck_name(key))
	_add("相手のデッキ", decks, names, &"foe_deck")
	_deck_note = SandNote.new(
		_describe_deck(), px(CAPTION_PX), SandPalette.today().soft, _broad - px(CAPTION)
	)
	pair("", CAPTION, _deck_note, _column)
	_add("CPUの速さ", SPEED_NAMES.keys(), SPEED_NAMES.values(), &"speed")
	_start_column(box, room() if portrait else RIGHT)
	_add("自分のHP", CpuMatchSettings.HP_CHOICES, CpuMatchSettings.HP_CHOICES, &"own_hp")
	_add("相手のHP", CpuMatchSettings.HP_CHOICES, CpuMatchSettings.HP_CHOICES, &"foe_hp")
	_add("マリガン", [false, true], MULLIGAN, &"mulligan")
	_add("後手のコイン", [false, true], MULLIGAN, &"coin")
	_add("相手の手札", [false, true], HAND, &"reveal_hand")
	var note := SandNote.new(PRACTICE_NOTE, px(CAPTION_PX), SandPalette.today().soft, _broad)
	_column.add_child(note)
	set_side(CANCEL, dismiss)
	set_go(GO, _on_go)


func _start_column(box: BoxContainer, broad: float) -> void:
	_column = VBoxContainer.new()
	_column.add_theme_constant_override("separation", px(LINE_GAP))
	box.add_child(_column)
	_broad = broad


func _add(caption: String, values: Array, labels: Array, what: StringName) -> void:
	var now := maxi(values.find(_settings.get(what)), 0)
	var on_picked := func(index: int) -> void:
		_settings.set(what, values[index])
		_deck_note.text = _describe_deck()
	var made := SandChoice.new(labels, now, px(UiPalette.T_BODY), _broad - px(CAPTION), unit)
	made.picked.connect(on_picked)
	pair(caption, CAPTION, made, _column)


func _describe_deck() -> String:
	if _settings.own_deck_index() >= 0:
		return OWN_NOTE
	var summary := CardCpuDecks.summary_of(_settings.foe_deck)
	return summary if not summary.is_empty() else ANY_NOTE


func _on_go() -> void:
	_settings.save()
	close()


static func _deck_name(key: String) -> String:
	var at := CpuMatchSettings.foe_deck_keys().find(key)
	if key.begins_with(CpuMatchSettings.OWN_PREFIX) and at >= 0:
		var index := int(key.trim_prefix(CpuMatchSettings.OWN_PREFIX))
		return OWN_DECK % CardDeckSave.list_decks()[index]["name"]
	var named := CardCpuDecks.name_of(key)
	return named if not named.is_empty() else ANY_DECK


## 強さを選ぶ窓に出す1行。標準から変えたものだけを並べ、練習ならその旨を続ける
## (設定は覚えておくため、変えたまま忘れて遊ばないように)。
static func summary_of(settings: CpuMatchSettings) -> String:
	var defaults := CpuMatchSettings.new()
	var parts: Array[String] = []
	if settings.first != defaults.first:
		parts.append("自分は" + FIRST_NAMES[settings.first])
	if settings.own_deck_index() >= 0 or CardCpuDecks.deck_ids().has(settings.foe_deck):
		parts.append("相手は" + _deck_name(settings.foe_deck))
	if settings.speed != defaults.speed:
		parts.append("CPUの速さは" + SPEED_NAMES[settings.speed])
	if settings.own_hp != defaults.own_hp:
		parts.append("自分のHPは%d" % settings.own_hp)
	if settings.foe_hp != defaults.foe_hp:
		parts.append("相手のHPは%d" % settings.foe_hp)
	if not settings.mulligan:
		parts.append("マリガンなし")
	if not settings.coin:
		parts.append("コインなし")
	if settings.reveal_hand:
		parts.append("相手の手札を見せる")
	if parts.is_empty():
		return DEFAULT_SUMMARY
	var said := JOIN.join(parts)
	return "%s\n%s" % [said, IS_PRACTICE] if settings.is_practice() else said
