class_name NoticeBoardPanel
extends SandWindow
## お知らせとプレゼントの窓(GameDesign.md 33章 / Architecture.md 10.22節)。上の語で2つを切り替える。
## お知らせは、横では左に回の一覧・右に本文、縦では一覧を本文の上へ1列に並べる。開いた時点で全部読んだことにする。

signal reward_claimed(from_rect: Rect2, amount: int)

enum Tab { NOTICES, GIFTS }

const WIDE := 940.0
const TABS := ["お知らせ", "プレゼント"]
const TAB_COUNT := "%s %d"
const UNREAD := "%s 新着"
const LIST := 196.0
const LIST_GAP := 26.0
const EMPTY := "まだお知らせはありません"
const NO_GIFT := "いま受け取れるプレゼントはありません"
const OFFLINE := "通信できるときに受け取れます"
const FAILED := "いま受け取れませんでした。接続を確かめてください"
const GOT_SET := "受け取りました。デッキ編集ですぐ使えます"
const GOT_ICON := "受け取りました。アカウント画面で選べます"
const UNTIL := "%s(%d月%d日まで)"

var _tab := Tab.NOTICES
var _selected: AnnouncementData
## 開いた時点の未読(開くと既読にするため、印は開く前の状態で描く)。
var _unread: Array[AnnouncementData] = []
var _said := ""
var _busy := false


func _init() -> void:
	super()
	wide = WIDE


## 受け取っていないプレゼントがあれば「プレゼント」、無ければ「お知らせ」を選んで開く。
func open() -> void:
	_unread.clear()
	for entry in AnnouncementLibrary.all():
		if AnnouncementLibrary.is_unread(entry):
			_unread.append(entry)
	AnnouncementLibrary.mark_all_read()
	var entries := AnnouncementLibrary.all()
	_selected = entries[0] if not entries.is_empty() else null
	_tab = Tab.GIFTS if _waiting_gifts() > 0 else Tab.NOTICES
	_said = ""
	rise()


func _fill() -> void:
	var labels := TABS.duplicate()
	if _waiting_gifts() > 0:
		labels[Tab.GIFTS] = TAB_COUNT % [TABS[Tab.GIFTS], _waiting_gifts()]
	title = TABS[_tab]
	var tabs := words(labels, _tab, 0.0, _on_tab)
	body.add_child(tabs)
	if _tab == Tab.GIFTS:
		_fill_gifts()
	else:
		_fill_notices()


func _on_tab(index: int) -> void:
	_tab = index as Tab
	refill()


# --- お知らせ -----------------------------------------------------------


func _fill_notices() -> void:
	if _selected == null:
		say(EMPTY, UiPalette.T_BODY, true)
		return
	var tall := spare() - SandChoice.row() - px(ROW_GAP)
	if portrait:
		var strip := _scroller(Vector2(room(), SandChoice.row()))
		strip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
		strip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		strip.add_child(_list(HBoxContainer.new()))
		body.add_child(strip)
		body.add_child(_article(Vector2(room(), tall - SandChoice.row() - px(ROW_GAP))))
		return
	var row := HBoxContainer.new()
	var strip := _scroller(Vector2(LIST, tall))
	strip.add_child(_list(VBoxContainer.new()))
	SandScroll.dress(strip, unit, true)
	row.add_theme_constant_override("separation", int(LIST_GAP))
	row.add_child(strip)
	row.add_child(_article(Vector2(room() - LIST - LIST_GAP, tall)))
	body.add_child(row)


func _list(box: BoxContainer) -> BoxContainer:
	box.add_theme_constant_override("separation", px(SandChoice.GAP) if portrait else 0)
	for entry in AnnouncementLibrary.all():
		var label := UNREAD % entry.version if _unread.has(entry) else entry.version
		var word := SandWord.make(label, SandWord.On.NIGHT, false)
		word.quiet = true
		word.chosen = entry == _selected
		word.pressed.connect(_on_entry.bind(entry))
		var cell := Control.new()
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var font_px := px(UiPalette.T_BODY)
		cell.custom_minimum_size = Vector2(SandText.width_of(label, font_px), SandChoice.row())
		var foot := Vector2(0.0, cell.custom_minimum_size.y * 0.5 + font_px * BASELINE)
		word.place(foot, font_px, HORIZONTAL_ALIGNMENT_LEFT, SandChoice.reach(font_px, unit))
		cell.add_child(word)
		box.add_child(cell)
	return box


func _article(box: Vector2) -> ScrollContainer:
	var scroll := _scroller(box)
	var palette := SandPalette.today()
	var text := RichTextLabel.new()
	text.bbcode_enabled = true
	text.fit_content = true
	text.scroll_active = false
	text.mouse_filter = Control.MOUSE_FILTER_PASS
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.add_theme_color_override("default_color", palette.text)
	text.add_theme_font_size_override("normal_font_size", px(UiPalette.T_BODY))
	text.add_theme_constant_override("line_separation", px(UiPalette.S2))
	text.text = AnnouncementText.to_bbcode(_selected.body, px(UiPalette.T_LEAD), palette.accent)
	scroll.add_child(text)
	SandScroll.dress(scroll, unit, true)
	return scroll


func _scroller(box: Vector2) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = box
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	TouchScroll.enable(scroll)
	return scroll


func _on_entry(entry: AnnouncementData) -> void:
	_selected = entry
	refill()


# --- プレゼント ---------------------------------------------------------


func _fill_gifts() -> void:
	var online := not _uid().is_empty()
	var gifts := GiftLibrary.listed(DailyMissionService.today())
	for gift in gifts:
		var row := ClaimRow.new()
		row.heading = gift.title
		row.note = _describe(gift)
		row.done = GiftLibrary.is_claimed(gift)
		row.can_claim = online
		if gift.kind == GiftData.Kind.CURRENCY:
			var payout := GiftLibrary.payout(gift)
			row.reward = CurrencyRules.label_text(payout) if payout > 0 else ""
		elif gift.kind == GiftData.Kind.ICON:
			row.icon_id = gift.icon_id
		else:
			var ids := CardSetLibrary.card_ids(gift.set_id)
			row.card = CardLibrary.find_by_id(ids[0]) if not ids.is_empty() else null
		row.claimed.connect(func(from: Rect2) -> void: _on_claimed(gift, row, from))
		body.add_child(row.lay(room(), unit))
	var note := _said
	if gifts.is_empty():
		note = NO_GIFT
	elif not online and _waiting_gifts() > 0:
		note = OFFLINE
	if not note.is_empty():
		say(note, CAPTION_PX, true)


static func _describe(gift: GiftData) -> String:
	var description := GiftLibrary.description_for(gift)
	if gift.expires.is_empty():
		return description
	var parts := gift.expires.split("-")
	return UNTIL % [description, int(parts[1]), int(parts[2])]


func _on_claimed(gift: GiftData, row: ClaimRow, from: Rect2) -> void:
	if _busy:
		return
	_busy = true
	row.hold_button()
	var payout := GiftLibrary.payout(gift)
	var ok: bool = await GiftService.claim(NetSession.client, _uid(), gift)
	_busy = false
	_said = ""
	if not ok and not GiftLibrary.is_claimed(gift):
		_said = FAILED
	elif ok and gift.kind == GiftData.Kind.ICON:
		_said = GOT_ICON
	elif ok and gift.kind == GiftData.Kind.CARD_SET:
		_said = GOT_SET
	elif ok and payout > 0:
		reward_claimed.emit(from, payout)
	if is_open():
		refill()


static func _waiting_gifts() -> int:
	return GiftLibrary.unclaimed_count(DailyMissionService.today())


static func _uid() -> String:
	if NetSession.client == null or NetSession.client.auth == null:
		return ""
	return NetSession.client.auth.uid
