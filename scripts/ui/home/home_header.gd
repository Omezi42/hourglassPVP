class_name HomeHeader
extends Control
## ホームの上の行(GameDesign.md 9章)。左から 名札 /(右端へ寄せて)日曜の知らせ・砂金・お知らせ・ルールブック・メニュー。
## 縦では名札の代わりに人の形の紋章を置き、日曜の知らせを下の行へ送る。

signal account_pressed
signal notice_pressed
signal learn_pressed
signal menu_pressed

const BASELINE := 0.36
const MONEY_GAP := 24.0
const BANNER_GAP := 26.0
## 縦の、日曜の知らせの行。
const PORTRAIT_BANNER_AT := Vector2(692.0, 118.0)

var money := SandMoney.new()
var book := HomeMark.make(UiPaint.Emblem.BOOK, "遊び方")
var _letter := HomeMark.make(UiPaint.Emblem.LETTER, "お知らせ")
var _menu := HomeMark.make(UiPaint.Emblem.MENU, "メニュー")
var _person := HomeMark.make(UiPaint.Emblem.PERSON, "アカウント")
var _nameplate := HomeNameplate.new()
var _banner := ""
var _layout: HomeLayout
var _money_seen := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for part: Control in [money, book, _letter, _menu, _person, _nameplate]:
		add_child(part)
	_nameplate.pressed.connect(func() -> void: account_pressed.emit())
	_person.pressed.connect(func() -> void: account_pressed.emit())
	_letter.pressed.connect(func() -> void: notice_pressed.emit())
	book.pressed.connect(func() -> void: learn_pressed.emit())
	_menu.pressed.connect(func() -> void: menu_pressed.emit())


func arrange(layout: HomeLayout) -> void:
	_layout = layout
	var at := Vector2(layout.header_right, layout.header_y)
	for mark: HomeMark in [_menu, book, _letter]:
		mark.place(at, layout.header_icon, layout.header_gap)
		at.x -= layout.header_gap
	var right := at.x + layout.header_gap - layout.header_icon - MONEY_GAP
	money.place(Vector2(right, layout.header_y), layout.money_font, layout.money_note)
	_person.visible = layout.portrait
	_nameplate.visible = not layout.portrait
	_person.place(
		Vector2(720.0 - layout.header_right, layout.header_y), layout.header_icon, layout.header_gap
	)
	_nameplate.position = Vector2(HomeLayout.MARGIN, layout.header_y - HomeNameplate.FACE.y * 0.5)
	queue_redraw()


## キャッシュ済みのプロフィールから描き直す。ここでは通信しない。
func refresh() -> void:
	_nameplate.show_profile(
		AccountService.display_name_or_default(),
		AccountService.icon_id(),
		AccountService.title_id()
	)
	money.set_amount(AccountService.currency(), _money_seen)
	_money_seen = true
	_banner = SundayEventRules.banner_text()
	refresh_notice()
	queue_redraw()


## 読んでいない回か受け取っていないプレゼントがあるときだけ赤い丸。数は受け取っていないプレゼントの件数。
func refresh_notice() -> void:
	var gifts := GiftLibrary.unclaimed_count(DailyMissionService.today())
	var fresh := gifts > 0 or AnnouncementLibrary.unread_count() > 0
	_letter.notice = gifts if fresh else HomeMark.NO_NOTICE


func _draw() -> void:
	if _banner.is_empty() or _layout == null:
		return
	var px := _layout.banner_font
	var at := PORTRAIT_BANNER_AT
	if not _layout.portrait:
		at = Vector2(money.position.x - BANNER_GAP, _layout.header_y + px * BASELINE)
	var color := SandPalette.today().accent
	SandText.line(self, _banner, at, px, color, HORIZONTAL_ALIGNMENT_RIGHT)
