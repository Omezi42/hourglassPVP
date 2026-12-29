class_name WelcomeDaysPanel
extends SandWindow
## はじめの7日の受け取り(GameDesign.md 23章)。`HomeScreen.offer_welcome_days()` が開く。
## テーマの日は、受け取れるカードが残っているテーマを並べて、1つ選んで受け取る。

## 受け取った瞬間、押した場所と額を運ぶ(残高へ飛ばすのは `HomeScreen`)。
signal reward_claimed(from_rect: Rect2, amount: int)

const WIDE := 620.0
const PICK_WIDE := 760.0
const TITLE := "はじめの7日"
const REWARD_PX := 22
const GO := "受け取る"
const CLOSE_GO := "閉じる"
const LOOK := "カードを見る"
const PICK_FIRST := "テーマを1つ選んでください"
const THEME_NOTE := "%d枚"
const NOTE := "来た日の数で進みます。続けて来なくても大丈夫です"
const PICK_NOTE := "1つ選ぶと、そのカードをすぐデッキに入れられます"
const FAILED := "通信に失敗しました。次にホームを開いたときに受け取れます"

var _day := 0
var _chosen := ""
var _busy := false
var _failed := false
var _rows := {}
var _preview := ShopSetPreview.new()


func _init() -> void:
	super()
	title = TITLE


func _ready() -> void:
	super()
	add_child(_preview)


func open() -> void:
	open_day(WelcomeDays.claimed_days() + 1)


## `day` は今日受け取る日(1〜7)。
func open_day(day: int) -> void:
	_day = day
	_chosen = ""
	_busy = false
	_failed = false
	wide = PICK_WIDE if WelcomeDays.offers_theme(day) else WIDE
	rise()


func _fill() -> void:
	hide_close()
	_rows.clear()
	body.add_child(DayHeaps.new(_day - 1, room(), unit))
	var picking := WelcomeDays.offers_theme(_day)
	if picking:
		say(PICK_NOTE, UiPalette.T_BODY)
		for set_id in WelcomeDays.theme_choices():
			body.add_child(_theme_row(set_id))
		var look := set_side(LOOK, func() -> void: _preview.open_set(_chosen))
		look.visible = not _chosen.is_empty()
	else:
		say(WelcomeDays.reward_text(_day), REWARD_PX).align = HORIZONTAL_ALIGNMENT_CENTER
	if _failed:
		say(FAILED, CAPTION_PX).color = SandPalette.danger
	elif not picking:
		say(NOTE, CAPTION_PX, true).align = HORIZONTAL_ALIGNMENT_CENTER
	set_go(CLOSE_GO if _failed else GO, close if _failed else _on_go)
	if picking and _chosen.is_empty() and not _failed:
		allow_go(false, PICK_FIRST)
	elif _busy:
		allow_go(false)


func _theme_row(set_id: String) -> SandRow:
	var count := THEME_NOTE % WelcomeDays.gift_card_total(set_id)
	var row := SandRow.new(CardSetLibrary.display_name(set_id), count, room(), unit)
	var cards: Array[CardData] = []
	for card_id in CardSetLibrary.card_ids(set_id):
		var card := CardLibrary.find_by_id(card_id)
		if card != null:
			cards.append(card)
	row.hold(cards)
	row.picks = true
	row.chosen = set_id == _chosen
	row.pressed.connect(_choose.bind(set_id))
	_rows[set_id] = row
	return row


func _choose(set_id: String) -> void:
	_chosen = set_id
	for key: String in _rows:
		(_rows[key] as SandRow).chosen = key == set_id
	_sides[0].visible = true
	allow_go(true)


## 通信の途中では閉じない。
func can_leave() -> bool:
	return not _busy


func _on_go() -> void:
	if _busy:
		return
	_busy = true
	allow_go(false)
	var from := _go.get_global_rect()
	var uid := NetSession.auth.uid if NetSession.auth != null else ""
	var before := int(AccountService.profile_value("currency", 0))
	var day: int = await WelcomeDays.claim(NetSession.client, uid, _chosen)
	_busy = false
	if day <= 0:
		_failed = true
		refill()
		return
	# 選んだテーマのカードを既に持っていた日は砂金になるため、実際に増えた額で見る。
	var gold := int(AccountService.profile_value("currency", 0)) - before
	if gold > 0:
		reward_claimed.emit(from, gold)
	close()
