extends RefCounted
## お知らせとプレゼント(GameDesign.md 33章 / Architecture.md 10.22節)と、砂術「プレゼント」(6章)を確かめる。

const FakeClient = preload("res://tools/tests/fake_firestore_client.gd")
const UID := "uid-gift"
const TEST_SAVE := "user://test_announcements.json"
const PAST := "2000-01-01"

var _assert: Callable


func run(assert_true: Callable) -> void:
	_assert = assert_true
	_test_present_draws_and_gives_itself()
	_test_present_set_is_not_sold()
	_test_sheep()
	_test_sheep_ends_fatigue()
	_test_announcement_text()
	_test_announcement_unread()
	_test_gift_listing()
	_test_gift_icons()
	await _test_gift_claim()
	await _test_skin_apology()


func _test_present_draws_and_gives_itself() -> void:
	var state := MatchState.new()
	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(CardLibrary.find_by_id("sand"))
	state.start_match(deck, deck.duplicate(), MatchState.Side.A, 12345)
	var side := MatchState.Side.A
	var foe := MatchState.Side.B
	state.hand[side].insert(0, CardLibrary.find_by_id("present"))
	state.mana[side] = MatchState.MAX_MANA
	state.max_mana[side] = MatchState.MAX_MANA
	var hand_before: int = state.hand[side].size()
	var foe_before: int = state.hand[foe].size()
	var deck_before: int = state.deck[foe].size()
	_assert.call(state.cast_spell(side, 0), "プレゼントを撃てた")
	_assert.call(state.hand[side].size() == hand_before, "撃った1枚が減り、1枚引く")
	_assert.call(state.hand[foe].size() == foe_before + 1, "相手の手札が1枚増える")
	_assert.call(state.hand[foe].back().id == "present", "相手に加わるのはプレゼント")
	_assert.call(state.deck[foe].size() == deck_before, "相手の山札は減らない")
	_assert.call(state.mana[side] == MatchState.MAX_MANA - 1, "コストは1")
	state.free()


func _test_present_set_is_not_sold() -> void:
	var card := CardLibrary.find_by_id("present")
	_assert.call(card != null and card.is_spell, "プレゼントは砂術")
	_assert.call(card.set_id == "gift_present", "プレゼントは配布のセット")
	_assert.call(CardSetLibrary.price("gift_present") == 0, "配布のセットは売らない")
	_assert.call(not CardSetLibrary.purchasable_ids().has("gift_present"), "はじめの7日のセット選びにも出ない")


## シープ: 出すたびに1ずつ大きくなり、山札の上から5枚のどこかへ次の1枚が加わる。
func _test_sheep() -> void:
	var sheep := CardLibrary.find_by_id("sheep")
	_assert.call(sheep != null and sheep.set_id == "gift_sheep", "シープは配布のセット")
	_assert.call(CardSetLibrary.price("gift_sheep") == 0, "シープは売らない")
	for seed_value in range(1, 21):
		var state := _sheep_match(seed_value)
		var side := MatchState.Side.A
		for count in 3:
			state.hand[side].insert(0, sheep)
			state.mana[side] = MatchState.MAX_MANA
			var hand_before: int = state.hand[side].size()
			var deck_before: int = state.deck[side].size()
			_assert.call(state.play_card(side, 0, count), "シープを出せる")
			var unit: CardInstance = state.board[side][count]
			_assert.call(
				unit.total_sand() == sheep.total_sand + count, "%d匹目は総量+%d" % [count + 1, count]
			)
			_assert.call(state.hand[side].size() == hand_before - 1, "手札は増えない")
			_assert.call(state.deck[side].size() == deck_before + 1, "山札が1枚増える")
			state.deck[side].erase(sheep)
		state.hand[side].insert(0, sheep)
		state.mana[side] = MatchState.MAX_MANA
		state.play_card(side, 0, 3)
		_assert.call(state.deck[side].find(sheep) in range(0, 5), "加わるのは上から5枚のどこか")
		var twin := SpellForecast.fork(state)
		_assert.call(CardFlockEffects.entered_count(twin, side, "sheep") == 4, "予測の写しも出した数を持つ")
		twin.free()
		_assert.call(
			CardFlockEffects.entered_count(state, MatchState.Side.B, "sheep") == 0, "相手の数は別に数える"
		)
		state.free()


## 山札が尽きた後に出すと山札が1枚になり、疲労が止まる。
func _test_sheep_ends_fatigue() -> void:
	var state := _sheep_match(7)
	var side := MatchState.Side.A
	state.deck[side].clear()
	state._deck_exhausted[side] = true
	state.hand[side].insert(0, CardLibrary.find_by_id("sheep"))
	state.play_card(side, 0, 0)
	_assert.call(state.deck[side].size() == 1, "空の山札にも加わる")
	var hp_before: int = state.hp[side]
	state.end_turn()
	_assert.call(state.hp[side] == hp_before, "山札があるうちは疲労を受けない")
	state.free()


func _sheep_match(seed_value: int) -> MatchState:
	var state := MatchState.new()
	var deck: Array = []
	for i in MatchState.DECK_SIZE:
		deck.append(CardLibrary.find_by_id("sand"))
	state.start_match(deck, deck.duplicate(), MatchState.Side.A, seed_value)
	state.mana[MatchState.Side.A] = MatchState.MAX_MANA
	state.max_mana[MatchState.Side.A] = MatchState.MAX_MANA
	return state


func _test_announcement_text() -> void:
	var body := "**あたらしいもの**\n- カード[A]が入ったよ\n\n**なおしたもの**\n- なおしたよ\n\n-# 遊ぶ → https://example.com"
	var text := AnnouncementText.to_bbcode(body, 22, Color.WHITE)
	_assert.call(text.contains("あたらしいもの[/color]"), "見出しの行は色付きの見出し: " + text)
	_assert.call(text.contains("・カード[lb]A]が入ったよ"), "項目は行頭の点、[ は逃がす: " + text)
	_assert.call(not text.contains("遊ぶ"), "リンクの行は出さない")
	_assert.call(not text.contains("**"), "太字の印は残さない")


func _test_announcement_unread() -> void:
	var entries := AnnouncementLibrary.all()
	_assert.call(not entries.is_empty(), "お知らせが同梱されている")
	if entries.is_empty():
		return
	_assert.call(entries.size() <= AnnouncementLibrary.MAX_LISTED, "一覧は上限まで")
	if entries.size() > 1:
		_assert.call(entries[0].version > entries[1].version, "新しい順に並ぶ")
	var saved_path := AnnouncementLibrary.save_path
	AnnouncementLibrary.save_path = TEST_SAVE
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	AnnouncementLibrary.forget_loaded()
	_assert.call(AnnouncementLibrary.unread_count() == 1, "はじめての起動では最新の1回だけが未読")
	_assert.call(AnnouncementLibrary.is_unread(entries[0]), "未読なのは最新の回")
	AnnouncementLibrary.mark_all_read()
	AnnouncementLibrary.forget_loaded()
	_assert.call(AnnouncementLibrary.unread_count() == 0, "開いたら全部読んだことになる(保存も残る)")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(TEST_SAVE))
	AnnouncementLibrary.save_path = saved_path
	AnnouncementLibrary.forget_loaded()


func _test_gift_listing() -> void:
	AccountService.reset()
	var first := _first_present()
	_assert.call(first != null, "はじめてのプレゼントが同梱されている")
	if first == null:
		return
	_assert.call(CardSetLibrary.has_set(first.set_id), "プレゼントのセットが存在する")
	var today := DailyMissionService.today()
	_assert.call(GiftLibrary.listed(today).has(first), "期限なしは受け取れる")
	var old := GiftData.new()
	old.id = "test_old"
	old.expires = PAST
	_assert.call(old.expired(today), "期限を過ぎた品は期限切れ")
	_assert.call(not old.expired(PAST), "期限の日はまだ受け取れる")


## 配るアイコンは定義があり、ショップに並ばない。
func _test_gift_icons() -> void:
	for gift in GiftLibrary.all():
		if gift.kind != GiftData.Kind.ICON:
			continue
		_assert.call(UserProfileLibrary.ICONS.has(gift.icon_id), "%s のアイコンが存在する" % gift.id)
		_assert.call(
			UserProfileLibrary.GIFT_ICON_IDS.has(gift.icon_id), "%s は配るアイコンに載っている" % gift.id
		)
	for icon_id in UserProfileLibrary.GIFT_ICON_IDS:
		_assert.call(
			not ShopCatalog.sells(ShopCatalog.Kind.ICON, icon_id), "%s はショップに並ばない" % icon_id
		)


func _test_gift_claim() -> void:
	AccountService.reset()
	var tree := Engine.get_main_loop() as SceneTree
	var auth := FirebaseAuth.new(null)
	auth.uid = UID
	var client = FakeClient.new(auth)
	tree.root.add_child(client)
	var path := AccountService.path(UID)
	client.store[path] = {"fields": {"currency": 10}, "update_time": "t0"}
	var first := _first_present()
	var today := DailyMissionService.today()
	var before := GiftLibrary.unclaimed_count(today)

	_assert.call(await GiftService.claim(client, UID, first), "受け取れる")
	var fields: Dictionary = client.store[path]["fields"]
	_assert.call((fields["claimed_gifts"] as Array).has(first.id), "受け取りの印が書かれる")
	_assert.call((fields["owned_card_sets"] as Array).has(first.set_id), "同じ書き込みでセットが渡る")
	_assert.call(AccountService.owns_card_set(first.set_id), "すぐデッキに入れられる")
	_assert.call(GiftLibrary.unclaimed_count(today) == before - 1, "未受け取りが1件減る")
	_assert.call(not await GiftService.claim(client, UID, first), "2回は受け取れない")

	var gold := GiftData.new()
	gold.id = "test_gold"
	gold.kind = GiftData.Kind.CURRENCY
	gold.amount = 300
	_assert.call(await GiftService.claim(client, UID, gold), "砂金のプレゼントも受け取れる")
	_assert.call(int(fields["currency"]) == 310, "砂金が足される")

	var badge := GiftData.new()
	badge.id = "test_icon"
	badge.kind = GiftData.Kind.ICON
	badge.icon_id = "sheep"
	_assert.call(await GiftService.claim(client, UID, badge), "アイコンのプレゼントも受け取れる")
	_assert.call((fields["owned_icons"] as Array) == ["sheep"], "同じ書き込みでアイコンが渡る")
	_assert.call(AccountService.owned_icon_ids().has("sheep"), "すぐ選べる")
	_assert.call(not await GiftService.claim(client, UID, badge), "アイコンも2回は受け取れない")
	_assert.call((fields["owned_icons"] as Array).size() == 1, "アイコンは重ならない")

	client.fail_reads = 1
	var other := GiftData.new()
	other.id = "test_offline"
	other.kind = GiftData.Kind.CURRENCY
	other.amount = 1
	_assert.call(not await GiftService.claim(client, UID, other), "読み取りに失敗したら書かない")
	_assert.call(int(fields["currency"]) == 310, "失敗しても砂金は変わらない")

	client.queue_free()
	AccountService.reset()


func _first_present() -> GiftData:
	for gift in GiftLibrary.all():
		if gift.id == "first_present":
			return gift
	return null


func _test_skin_apology() -> void:
	AccountService.reset()
	var apology := _gift_by_id("skin_apology")
	_assert.call(apology != null, "スキン廃止のおわびが同梱されている")
	if apology == null:
		return
	var today := DailyMissionService.today()
	_assert.call(not GiftLibrary.listed(today).has(apology), "スキンを持たない人には出ない")
	var tree := Engine.get_main_loop() as SceneTree
	var auth := FirebaseAuth.new(null)
	auth.uid = UID
	var client = FakeClient.new(auth)
	tree.root.add_child(client)
	var path := AccountService.path(UID)
	client.store[path] = {
		"fields":
		{
			"currency": 10,
			"owned_skins": ["a", "b", "c"],
			"disabled_skins": ["a"],
			"enabled_skins": ["b"],
		},
		"update_time": "t0"
	}
	await AccountService.load_profile(client, UID)
	_assert.call(AccountService.retired_skin_count() == 3, "プロフィールの読み込みでスキンの枚数を控える")
	_assert.call(GiftLibrary.listed(today).has(apology), "スキンを持つ人には出る")
	_assert.call(GiftLibrary.payout(apology) == 1500, "額は1枚あたり × 枚数")
	_assert.call(GiftLibrary.description_for(apology).contains("3枚"), "説明に枚数を添える")
	_assert.call(await GiftService.claim(client, UID, apology), "受け取れる")
	var fields: Dictionary = client.store[path]["fields"]
	_assert.call(int(fields["currency"]) == 1510, "枚数ぶんの砂金が足される")
	_assert.call((fields["claimed_gifts"] as Array).has("skin_apology"), "受け取りの印が書かれる")
	for key in ["owned_skins", "disabled_skins", "enabled_skins"]:
		_assert.call((fields[key] as Array).is_empty(), "%s が空になる" % key)
	_assert.call(AccountService.retired_skin_count() == 0, "控えた枚数も0になる")
	_assert.call(GiftLibrary.listed(today).has(apology), "受け取り済みの行は残る")
	_assert.call(GiftLibrary.is_claimed(apology), "受け取り済みになる")
	_assert.call(not await GiftService.claim(client, UID, apology), "2回は受け取れない")
	_assert.call(int(fields["currency"]) == 1510, "2回目は足されない")

	var other := GiftData.new()
	other.id = "test_zero"
	other.kind = GiftData.Kind.CURRENCY
	other.amount = 500
	other.audience = GiftData.Audience.SKIN_BUYERS
	_assert.call(await GiftService.claim(client, UID, other), "件数0でも印は付く")
	_assert.call(int(fields["currency"]) == 1510, "件数0なら砂金は足されない")

	client.queue_free()
	AccountService.reset()


func _gift_by_id(id: String) -> GiftData:
	for gift in GiftLibrary.all():
		if gift.id == id:
			return gift
	return null
