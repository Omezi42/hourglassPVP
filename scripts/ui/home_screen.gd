class_name HomeScreen
extends SandScreen
## ホーム画面(GameDesign.md 9章)。**1画面に収め、タブを持たない。**
## 空 = 今日の砂時計・ミッション・ソロモード(今日見るもの)/ 板 = 「対戦する」/ 砂 = デッキ編集・砂時計図鑑・ショップ(そろえるもの)。
## 置き場所は `HomeLayout`。押した先へ移るのは `Main` で、この画面は信号を出すだけ。

signal online_resume_requested(record: Dictionary)
## 板「対戦する」。対局の種類を選ぶ画面へ。
signal battle_requested
## 「ソロモード」。関門・今週の主・リーサルパズル・CPU戦を選ぶ画面へ。
signal solo_requested
signal deck_list_requested
signal hourglass_list_requested
signal spotlight_requested(card: CardData)
## 今日のカードが読めた。色を替えるのは `Main`(対局の途中で替わらないように)。
signal day_changed(art_key: String)
signal shop_requested
signal tutorial_requested
signal rules_requested
signal screen_guide_requested
signal keyword_dict_requested
signal account_requested

const FREE_PACK := "今日の無料パックがあります"
const DECK_NOTE := "%s  %d枚"
const COLLECTION_NOTE := "収集 %d/%d種"
const NEXT_FLAG_FONT := 14
const PORTRAIT_NEXT_FLAG_FONT := 20

var settings_panel: SettingsPanel

var _layout := HomeLayout.of(false)
var _motes := SkyMotes.new()
var _glass := TodayGlass.new()
var _glass_tap := SandTap.new()
var _today := TodayName.new()
var _plank := HomePlank.new()
var _header := HomeHeader.new()
var _missions := HomeMissions.new()
var _solo := HomeSolo.new()
var _decks := HomeProp.make(HomeProp.Kind.CARDS, "デッキ編集")
var _almanac := HomeProp.make(HomeProp.Kind.BOOK, "砂時計図鑑")
var _shop := HomeProp.make(HomeProp.Kind.CHEST, "ショップ")
var _plank_mark := NextMark.new()
var _solo_mark := NextMark.new()
## 読めた今日のカードと、その日(`SpotlightMemory.day_key()`)。日が変わったときだけ読み直す。
var _spotlight: CardData
var _spotlight_day := ""
var _learn_menu := LearnMenu.new()
## 最初に開いたときだけ作る。
var _notice_panel: NoticeBoardPanel
var _mission_panel: DailyMissionPanel
var _welcome_panel: WelcomeDaysPanel
var _welcome_checking := false
var _sunaeru_hint: HomeSunaeruHint


func _init() -> void:
	super("home")
	for part: Control in [_motes, _plank, _glass]:
		middle.add_child(part)
	_plank.add_child(_plank_mark)
	_plank.sand = PlankSand.new(_pose_name)
	_view.over_sand().add_child(_plank.sand)
	for part: Control in [_glass_tap, _today, _missions, _solo, _decks, _almanac, _shop, _header]:
		face.add_child(part)
	_solo.add_child(_solo_mark)
	_today.show_name("")


func _ready() -> void:
	settings_panel = SettingsPanel.new()
	add_child(settings_panel)
	add_child(_learn_menu)
	_connect_entries()
	apply_orientation(ScreenOrientation.is_portrait())
	refresh_account()
	refresh_entries()


func _connect_entries() -> void:
	_plank.battle_requested.connect(func() -> void: battle_requested.emit())
	_plank.resume_requested.connect(
		func(record: Dictionary) -> void: online_resume_requested.emit(record)
	)
	_plank.felt.connect(_carry_glass)
	_plank.rider.shook.connect(_glass.jolt)
	_plank.rider.landed.connect(_glass.dust)
	_plank.watch.counted.connect(look_up_today)
	_glass.hold(_glass_tap)
	_today.pressed.connect(func() -> void: spotlight_requested.emit(_spotlight))
	_missions.pressed.connect(_on_mission_requested)
	_solo.pressed.connect(func() -> void: solo_requested.emit())
	_decks.pressed.connect(func() -> void: deck_list_requested.emit())
	_almanac.pressed.connect(func() -> void: hourglass_list_requested.emit())
	_shop.pressed.connect(func() -> void: shop_requested.emit())
	_header.account_pressed.connect(func() -> void: account_requested.emit())
	_header.notice_pressed.connect(_on_notice_requested)
	_header.learn_pressed.connect(func() -> void: _learn_menu.open())
	_header.menu_pressed.connect(func() -> void: settings_panel.open())
	_learn_menu.tutorial_requested.connect(func() -> void: tutorial_requested.emit())
	_learn_menu.rules_requested.connect(func() -> void: rules_requested.emit())
	_learn_menu.screen_guide_requested.connect(func() -> void: screen_guide_requested.emit())
	_learn_menu.keyword_dict_requested.connect(func() -> void: keyword_dict_requested.emit())


## 板の上に立つ今日の砂時計を、板と一緒に動かす。
func _carry_glass() -> void:
	_glass.position.y = _layout.glass_at.y + _plank.drop_of(_plank.rider)
	_glass.rotation = _plank.rider.lean
	_plank_mark.edge_shown = 1.0 - _plank.slant()


func apply_orientation(to_portrait: bool) -> void:
	_layout = HomeLayout.of(to_portrait)
	super(to_portrait)
	_learn_menu.apply_orientation(to_portrait)
	if _sunaeru_hint != null and is_instance_valid(_sunaeru_hint):
		_sunaeru_hint.apply_orientation(to_portrait)


func _compose() -> void:
	_motes.spread(Vector2(ScreenOrientation.base_size().x, _layout.plank.position.y))
	_plank.arrange(_layout)
	_glass.stand(_layout.glass_at, _layout.glass_height)
	_glass_tap.size = _layout.glass_touch
	_glass_tap.position = (
		_layout.glass_at - Vector2(_layout.glass_touch.x * 0.5, _layout.glass_touch.y)
	)
	_today.arrange(_layout)
	_missions.arrange(_layout)
	_solo.arrange(_layout)
	_header.arrange(_layout)
	var ground := SandLand.ground_of(_pose_name)
	var props: Array[HomeProp] = [_decks, _almanac, _shop]
	for i in props.size():
		props[i].arrange(_layout, i, ground)
	_place_marks()


## 出したところで、待っている人の数と今日のカードを読む(見えていない画面は通信しない)。
func opened() -> void:
	_plank.watch.look()


## 対局へ入る入口・ソロモードの状態を読み直す。
func refresh_entries() -> void:
	_plank.refresh()
	_solo.show_status(SoloStatus.current())
	_place_marks()


## 対局から戻ってきたときに、板へ残っている待機の状態を解く。
func reset_entries() -> void:
	_plank.reset()
	refresh_entries()


## 残高・名札・知らせ・今日のミッション・砂の3つの状態を、キャッシュ済みの値から描き直す。ここでは通信しない。
func refresh_account() -> void:
	_header.refresh()
	_missions.show_rows(DailyMissionService.missions(NetSession.uid()))
	_decks.show_note(_deck_note())
	var collected := AccountService.collected_card_counts()
	_almanac.show_note(COLLECTION_NOTE % [collected.x, collected.y])
	_shop.show_note(
		(
			FREE_PACK
			if AccountService.free_pack_available()
			else CurrencyRules.label_text(AccountService.currency())
		)
	)


func _deck_note() -> String:
	var decks := CardDeckSave.list_decks()
	# 保存デッキが無くてもプリセット「基本」で対戦できる(GameDesign.md 18章)。
	var deck_name := String(CardPresetDecks.PRESETS[0]["name"])
	if not decks.is_empty():
		var index := clampi(CardDeckSave.selected_index(), 0, decks.size() - 1)
		deck_name = String(decks[index]["name"])
	return DECK_NOTE % [deck_name, CardDeckSave.selected_deck().size()]


## 今日のカードを読む(正午をまたいだときと、まだ読めていないときだけ)。読めたら画面の色もその砂に替わる。
func look_up_today() -> void:
	var day := SpotlightMemory.day_key()
	if day == _spotlight_day:
		return
	_spotlight_day = day
	var card := await CardSpotlight.fetch(NetSession.client)
	if card == null:
		_spotlight_day = ""
		return
	_spotlight = card
	SpotlightMemory.keep(day, card.art_key())
	_today.show_name(card.display_name)
	if SandPalette.today_key() != card.art_key():
		day_changed.emit(card.art_key())


## 次にやってほしい入口1つにだけ「つぎはここ」(GameDesign.md 18章)。
func _place_marks() -> void:
	_plank_mark.take_down()
	_solo_mark.take_down()
	if not _plank.ready_to_battle or _plank.resuming:
		return
	var px := PORTRAIT_NEXT_FLAG_FONT if portrait else NEXT_FLAG_FONT
	match NextStep.current():
		NextStep.Entry.NONE:
			return
		NextStep.Entry.CPU:
			var width := _plank.size.x
			_plank_mark.hang(Vector2.ZERO, width, Vector2(width - UiPalette.S4, 0.0), px)
		_:
			var at := _solo.mark_at()
			_solo_mark.hang(Vector2(0.0, 0.0), _solo.size.x, at, px, true)


## デイリーミッション(GameDesign.md 23章)。**受け取ると残高が動く**ため、閉じたら読み直す。
func _on_mission_requested() -> void:
	if _mission_panel == null:
		_mission_panel = DailyMissionPanel.new()
		_mission_panel.closed.connect(refresh_account)
		_mission_panel.reward_claimed.connect(_fly_reward.bind(_mission_panel))
		add_child(_mission_panel)
	_mission_panel.open()


## お知らせとプレゼント(GameDesign.md 33章)。
func _on_notice_requested() -> void:
	if _notice_panel == null:
		_notice_panel = NoticeBoardPanel.new()
		_notice_panel.closed.connect(refresh_account)
		_notice_panel.reward_claimed.connect(_fly_reward.bind(_notice_panel))
		add_child(_notice_panel)
	else:
		move_child(_notice_panel, get_child_count() - 1)
	_notice_panel.open()
	_header.refresh_notice()


## 受け取った砂金を、押した位置から残高へ飛ばす。数値は通信が確定するまで正しく読めないため、
## ここでは脈だけを出す(残高はパネルを閉じたときに読み直す)。
func _fly_reward(from_rect: Rect2, _amount: int, host: Control) -> void:
	await CardFlightFx.fly(host, from_rect, _header.money.get_global_rect())
	_header.money.bump()


## はじめの7日(GameDesign.md 23章)。ホームを出すたびに `Main` が呼ぶ。今日のぶんがまだなら札を出す。
## **通信できないときは出さない**(受け取れないため)。サインインを待つ間に二重に開かない。
func offer_welcome_days() -> void:
	if _welcome_checking or NetSession.auth == null:
		return
	if _welcome_panel != null and _welcome_panel.visible:
		return
	_welcome_checking = true
	var signed_in: bool = await NetSession.sign_in()
	_welcome_checking = false
	if not signed_in or not visible or not WelcomeDays.can_claim_today():
		return
	if _welcome_panel == null:
		_welcome_panel = WelcomeDaysPanel.new()
		_welcome_panel.closed.connect(refresh_account)
		_welcome_panel.reward_claimed.connect(_fly_reward.bind(self))
		add_child(_welcome_panel)
	else:
		move_child(_welcome_panel, get_child_count() - 1)
	_welcome_panel.open()


## 誘導対局を飛ばして初めてホームへ来た人へ、すなえるが練習の入口(ルールブック)を示す(GameDesign.md 18章)。
## 1回きり(出すかどうかは `Main` が決める)。ルールブックを開く・吹き出しを押す・ほかへ移ると消える。
func offer_sunaeru_hint() -> void:
	if _sunaeru_hint != null and is_instance_valid(_sunaeru_hint):
		return
	_sunaeru_hint = HomeSunaeruHint.new(_header.book)
	add_child(_sunaeru_hint)
	_sunaeru_hint.show_hint(portrait)
	_header.book.pressed.connect(_sunaeru_hint.dismiss, CONNECT_ONE_SHOT)
