extends RefCounted
## 対局中の演出のうち、**描画を伴わずに検証できるもの**(GameDesign.md 9章)。
## 揺れの累積・減衰と、効果音の高さの取り違えを見る。
## 見た目そのものは非ヘッドレスのレンダリングで確認する(Architecture.md 11章)。


func run(assert_true: Callable) -> void:
	_test_shake_returns_to_its_base_position(assert_true)
	_test_shake_takes_the_larger_amount_instead_of_stacking(assert_true)
	_test_shake_does_nothing_without_targets(assert_true)
	_test_every_sound_has_its_own_file(assert_true)
	_test_hover_sound_is_throttled(assert_true)
	_test_every_vessel_can_ring(assert_true)
	_test_same_sound_plays_once_per_frame(assert_true)
	_test_match_sound_follows_the_pieces(assert_true)
	_test_glass_film_starts_on_the_vessel(assert_true)
	_test_results_wait_for_their_effect(assert_true)
	_test_flip_keeps_the_owed_look(assert_true)
	_test_flip_lands_without_a_jump(assert_true)
	_test_sample_boards_open_without_damage(assert_true)


## 揺れは必ず元の位置へ戻る。**基準を控えずに position へ足すと戻らなくなる**ため、
## 盤面が少しずつずれていく不具合の回帰テストにあたる。
func _test_shake_returns_to_its_base_position(assert_true: Callable) -> void:
	var target := Control.new()
	target.position = Vector2(190, 74)
	var shake := CardMatchShake.new()
	var targets: Array[Control] = [target]
	shake.bind(targets)
	shake.hit(5)
	shake.tick(0.05)
	assert_true.call(target.position != Vector2(190, 74), "揺れている間は基準の位置から動いている")
	# 尺を超えて進めれば、何回に分けて進めても元へ戻る。
	shake.tick(CardMatchShake.DURATION)
	assert_true.call(target.position.is_equal_approx(Vector2(190, 74)), "揺れが収まると元の位置へ戻る")
	shake.tick(0.5)
	assert_true.call(target.position.is_equal_approx(Vector2(190, 74)), "収まった後は動かし続けない")
	target.free()


## 連撃や6枠が並ぶ中盤で揺れが累積しないこと(GameDesign.md 9章)。
func _test_shake_takes_the_larger_amount_instead_of_stacking(assert_true: Callable) -> void:
	var target := Control.new()
	var shake := CardMatchShake.new()
	var targets: Array[Control] = [target]
	shake.bind(targets)
	# 上限に達する強さで2回続けて当てても、振れ幅は上限を超えない。
	shake.hit(99)
	shake.hit(99)
	var worst := 0.0
	for i in 20:
		shake.tick(0.005)
		worst = maxf(worst, absf(target.position.x))
	assert_true.call(worst <= CardMatchShake.MAX_AMOUNT + 0.001, "揺れは足し合わせず上限で頭打ちになる")
	assert_true.call(worst > 0.0, "上限の範囲では実際に揺れている")
	target.free()


## 対象を登録する前に当たっても落ちないこと(パズル・リプレイの入口で起こりうる)。
func _test_shake_does_nothing_without_targets(assert_true: Callable) -> void:
	var shake := CardMatchShake.new()
	shake.hit(4)
	shake.tick(0.1)
	assert_true.call(true, "対象が無くても揺れの呼び出しで落ちない")


## 出来事ごとに専用の音を持つ(GameDesign.md 9章)。**同じ音源を指していたら
## 音だけで出来事を聞き分けられない**ため、全種が別々の実在するファイルを指すことを見る。
func _test_every_sound_has_its_own_file(assert_true: Callable) -> void:
	var seen := {}
	for sfx: int in SoundBank.Sfx.values():
		var path: String = SoundBank.SFX_PATHS.get(sfx, "")
		assert_true.call(ResourceLoader.load(path) != null, "音源が読める: %s" % path)
		assert_true.call(not seen.has(path), "音源が他と重ならない: %s" % path)
		seen[path] = true


## ホバー音は短い間隔では重ねない(手札をなぞったときに連打にしない)。
func _test_hover_sound_is_throttled(assert_true: Callable) -> void:
	SoundBank.play_log.clear()
	SoundBank.play(SoundBank.Sfx.HOVER)
	SoundBank.play(SoundBank.Sfx.HOVER)
	var hovers := SoundBank.play_log.count(SoundBank.Sfx.HOVER)
	assert_true.call(SoundBank.get_sfx_volume() <= 0.0 or hovers == 1, "続けて乗ってもホバー音は1回")
	SoundBank.play_log.clear()


## 器の素材・砂の段・手前と奥のすべてに音があり、器のデータがその素材だけを指すこと。
func _test_every_vessel_can_ring(assert_true: Callable) -> void:
	for kind in SoundBank.VESSELS:
		for step in SoundBank.VESSEL_STEPS.size() + 1:
			for far: bool in [false, true]:
				var path := SoundBank._path_of(SoundBank.VESSEL_PATH % [kind, step], far)
				assert_true.call(ResourceLoader.exists(path), "器の鳴りがある: %s" % path)
	for sfx in SoundBank.FAR_SOUNDS:
		var path := SoundBank._path_of(SoundBank.SFX_PATHS[sfx], true)
		assert_true.call(ResourceLoader.exists(path), "奥の丘の版がある: %s" % path)
	for file in ResourceLoader.list_directory(HourglassForms.FORM_DIR):
		var form: HourglassFormData = HourglassForms.form(file.get_basename())
		assert_true.call(form.rings_as in SoundBank.VESSELS, "鳴る素材が決まっている: %s" % file)


## 全体への効果で駒の数だけ同じ音が重ならないこと。
func _test_same_sound_plays_once_per_frame(assert_true: Callable) -> void:
	if SoundBank.get_sfx_volume() <= 0.0:
		return
	SoundBank._last_frame.clear()
	SoundBank.play_log.clear()
	SoundBank.play(SoundBank.Sfx.UNIT_BREAK)
	SoundBank.play(SoundBank.Sfx.UNIT_BREAK)
	SoundBank.play(SoundBank.Sfx.UNIT_BREAK, true)
	assert_true.call(SoundBank.play_log.size() == 2, "同じフレームの同じ音は1度。手前と奥は別の音")
	SoundBank.play_log.clear()


## 対局の音が、駒の動きの節目に付いてくること(GameDesign.md 9章)。
func _test_match_sound_follows_the_pieces(assert_true: Callable) -> void:
	if SoundBank.get_sfx_volume() <= 0.0:
		return
	var screen := CardMatchScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var state := MatchState.new()
	state.hp = {MatchState.Side.A: 1, MatchState.Side.B: 1}
	screen.state = state
	screen.sound.watch(state)
	var view: CardView = screen._own_slots[0]
	view.card = CardLibrary.find_by_id("hammer")
	var beat := func(kind: CardUnitFx.Beat, amount: int) -> Array:
		SoundBank._last_frame.clear()
		SoundBank.play_log.clear()
		view.motion.beat.emit(kind, amount)
		return SoundBank.play_log.duplicate()
	var land := CardUnitFx.Beat.LAND
	assert_true.call(
		beat.call(land, 2) == [SoundBank.Sfx.PLACE_HEAVY, SoundBank.Sfx.VESSEL], "据わる音に器の鳴りが重なる"
	)
	screen.sound.strike_hit(view, screen._foe_slots[0])
	assert_true.call(beat.call(CardUnitFx.Beat.HURT, 3).is_empty(), "攻撃が当たった直後の被ダメージは鳴らさない")
	SoundBank.play_log.clear()
	screen.free()


## 硝子の膜は、現れた最初の描画から器に重なること(器が次に動くまで、枠の左上に浮かない)。
func _test_glass_film_starts_on_the_vessel(assert_true: Callable) -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	for given_later: bool in [false, true]:
		var view := CardView.new()
		root.add_child(view)
		var unit := CardInstance.new(CardLibrary.find_by_id("sand" if given_later else "glass"))
		view.show_unit(unit)
		var layer := view.art_layer
		if given_later:
			layer._show_vessel()
			unit.glass_intact = true
			view.show_unit(unit)
		layer._show_vessel()
		assert_true.call(layer._film.visible, "硝子が残っている駒に膜が掛かる")
		assert_true.call(layer._film.position == layer._vessel.position, "膜は器と同じ所から現れる")
		view.free()


## 効果の結果は、演出が届くまで盤面を描き直しても見せない(GameDesign.md 9章)。
func _test_results_wait_for_their_effect(assert_true: Callable) -> void:
	var screen := CardMatchScreen.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	var state := MatchState.new()
	state.hp = {MatchState.Side.A: 9, MatchState.Side.B: 9}
	for each: int in state.hp:
		var row_of := []
		row_of.resize(MatchState.BOARD_SIZE)
		state.board[each] = row_of
	screen.state = state
	var redraw := func() -> void:
		screen._refresh_row(screen._own_slots, MatchState.Side.A)
		screen._refresh_row(screen._foe_slots, MatchState.Side.B)
	var side := MatchState.Side.A
	var row: Array = state.board[side]
	row[0] = CardInstance.new(CardLibrary.find_by_id("sand"))
	redraw.call()
	var arrivals: CardMatchArrivals = screen.effect_strike.arrivals
	var own: CardView = screen._own_slots[0]
	var empty: CardView = screen._own_slots[1]
	arrivals.hold(
		[{"side": side, "slot": 0}, {"side": side, "slot": 1}, {"side": side, "slot": -1}], 1
	)
	arrivals.hold([{"side": side, "slot": 0}], 2)
	row[0].grant_keyword(CardEnums.Keyword.GLASS)
	row[1] = CardInstance.new(CardLibrary.find_by_id("glass"))
	redraw.call()
	own.stats.catch_up()
	assert_true.call(not own.shown.glass_intact, "届く前に描き直しても、与えた硝子は見えない")
	assert_true.call(empty.unit == null, "届く前に描き直しても、出した駒は見えない")
	arrivals.land(side, 1, 1, 1.0)
	assert_true.call(empty.unit == row[1] and empty.motion.rising(), "届いた瞬間に、出した駒が砂から立つ")
	assert_true.call(empty.exhausted, "出した駒は、立ったときから「まだ動けない」見た目")
	arrivals.land(side, 0, 1, 1.0)
	assert_true.call(not own.shown.glass_intact, "次の演出も狙う駒の印は、そちらが届くまで待つ")
	arrivals.land(side, 0, 2, 1.0)
	assert_true.call(own.shown.glass_intact, "届いた瞬間に、硝子が見える")
	# 奪った駒は、元の枠が待っているあいだ移った先へ出さない。
	arrivals.hold([{"side": side, "slot": 0}], 3)
	var foe: Array = state.board[MatchState.Side.B]
	foe[0] = row[0]
	row[0] = null
	redraw.call()
	assert_true.call(own.unit == foe[0], "奪われる駒は、届くまで元の枠に居る")
	assert_true.call(screen._foe_slots[0].unit == null, "奪われる駒は、届くまで移った先に出ない")
	arrivals.clear()
	redraw.call()
	assert_true.call(own.unit == null and screen._foe_slots[0].unit == foe[0], "演出が終われば移る")
	arrivals.hold([{"side": MatchState.Side.B, "slot": 0}], 4)
	foe[0] = CardInstance.new(CardLibrary.find_by_id("glass"))
	redraw.call()
	assert_true.call(screen._foe_slots[0].unit != foe[0], "置き換わる駒は、届くまで前の駒のまま")
	arrivals.land(MatchState.Side.B, 0, 4, 1.0)
	assert_true.call(screen._foe_slots[0].unit == foe[0], "届いた瞬間に、駒が置き換わる")
	screen.free()


## 反転の途中に描き直しても、回りきったところで印がそろう。
func _test_flip_keeps_the_owed_look(assert_true: Callable) -> void:
	var view := CardView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var unit := CardInstance.new(CardLibrary.find_by_id("sand"))
	view.show_unit(unit)
	view.stats.hold(unit)
	unit.flip()
	unit.grant_keyword(CardEnums.Keyword.GLASS)
	view.show_unit(unit)
	assert_true.call(
		not view.shown.glass_intact and view.stats.health != unit.health, "回っている間は前のまま"
	)
	view.stats.release()
	assert_true.call(view.shown.glass_intact and view.stats.health == unit.health, "回りきると合う")
	view.free()


## 回りきったコマで、上下の砂が反転後の量になっていること(前の量から流し直すと、砂が一瞬戻って見える)。
func _test_flip_lands_without_a_jump(assert_true: Callable) -> void:
	var view := CardView.new()
	(Engine.get_main_loop() as SceneTree).root.add_child(view)
	var unit := CardInstance.new(CardLibrary.find_by_id("sand"))
	unit.health = 4
	unit.attack = 1
	view.show_unit(unit)
	# 砂の量は、駒を描くときに書かれる。
	view.stats.write(false)
	view.stats.hold(unit)
	unit.flip()
	view.show_unit(unit)
	assert_true.call(view.motion.levels == Vector2(4, 1), "回っている間の砂は前のまま")
	view.motion.finish_flip()
	assert_true.call(view.motion.levels == Vector2(1, 4), "回りきったコマで、砂が反転後の量になる")
	view.motion.finish_flip()
	assert_true.call(view.motion.levels == Vector2(1, 4), "値を待たせていない駒の砂は入れ替えない")
	view.free()


## 体力を書き換えて始まる見本(能力の実演・画面の見かた)が、24との差を受けたダメージとして出さないこと。
func _test_sample_boards_open_without_damage(assert_true: Callable) -> void:
	var root := (Engine.get_main_loop() as SceneTree).root
	var demo := CardEffectPreview.new()
	root.add_child(demo)
	demo._card = CardLibrary.find_by_id("sand")
	demo._ensure_screen()
	var opens_still := func(pane: MatchPane, what: String) -> void:
		var screen := pane._screen
		var foe := MatchState.other_side(screen.my_side)
		for pair: Array in [[screen._own_bar, screen.my_side], [screen._foe_bar, foe]]:
			var mark: MatchHpMark = pair[0]._hp
			assert_true.call(mark.hp == screen.state.hp[pair[1]], "%s: 書き換えた体力が出る" % what)
			assert_true.call(not mark._float.visible, "%s: 始まりに体力の増減を出さない" % what)
	# 2段目からは、前の段の体力からも動かさない。
	for step in ["1段目", "2段目"]:
		demo._lay(CardEffectPlan.Kind.PLAY)
		opens_still.call(demo, "能力の実演の" + step)
	demo.free()
	var guide := GuideBoard.new()
	root.add_child(guide)
	guide.show_part(GuideScene.whole(), "bars", false)
	opens_still.call(guide, "画面の見かた")
	guide.free()
