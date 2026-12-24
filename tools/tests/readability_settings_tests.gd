extends RefCounted

## 読みやすさの設定(GameDesign.md 9章)の検証。
## 文字の大きさ「大」が場のバッジへ効くことと、「演出を短く」の保存・尺の倍率。
## 判定はハーネス側の_assert_trueをCallableで受け取って共有する。


func run(assert_true: Callable) -> void:
	_stat_badges(assert_true)
	_short_fx(assert_true)


func _stat_badges(assert_true: Callable) -> void:
	TextSize.set_for_test(false)
	assert_true.call(
		is_equal_approx(CardMatchLayout.landscape().stat_text_factor(), 1.0),
		"standard text size should leave the board badges alone"
	)
	TextSize.set_for_test(true)
	assert_true.call(
		is_equal_approx(CardMatchLayout.landscape().stat_text_factor(), TextSize.LARGE_FACTOR),
		"large text size should enlarge the landscape board badges"
	)
	var portrait_factor := CardMatchLayout.portrait_set().stat_text_factor()
	assert_true.call(
		portrait_factor > 1.0 and portrait_factor < TextSize.LARGE_FACTOR,
		"large text size should enlarge the portrait badges, but less than landscape"
	)
	TextSize.set_for_test(false)


## user://の実データを壊さないよう、控える → 書く → 戻す の往復にする。
func _short_fx(assert_true: Callable) -> void:
	var backup := FileAccess.get_file_as_string(ShortFx.SAVE_PATH)
	var had_file := FileAccess.file_exists(ShortFx.SAVE_PATH)

	ShortFx.set_for_test(false)
	assert_true.call(not ShortFx.is_on(), "short fx should default to off")
	assert_true.call(is_equal_approx(ShortFx.factor(), 1.0), "off should leave durations alone")
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(false), 1.0), "off keeps the first-time rate"
	)
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(true), SignatureFxPlayer.SHORT_RATE),
		"off keeps the repeat rate"
	)
	assert_true.call(
		is_equal_approx(SandGroove.break_seconds(), SandGroove.BREAK_SECONDS),
		"off keeps the breaking length of the health groove"
	)

	ShortFx.set_for_test(true)
	assert_true.call(is_equal_approx(ShortFx.factor(), 0.5), "on halves durations")
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(false), 0.5), "on halves the signature fx"
	)
	assert_true.call(
		is_equal_approx(SignatureFxPlayer.rate(true), SignatureFxPlayer.SHORT_RATE * 0.5),
		"on halves the repeat signature fx too"
	)
	assert_true.call(
		is_equal_approx(SandGroove.break_seconds(), SandGroove.BREAK_SECONDS * 0.5),
		"on halves the breaking of the health groove"
	)

	ShortFx.set_for_test(false)
	ShortFx.set_on(true)
	var file := FileAccess.open(ShortFx.SAVE_PATH, FileAccess.READ)
	var saved: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	assert_true.call(
		saved is Dictionary and saved.get(ShortFx.KEY_ON) == true, "turning on should be saved"
	)

	ShortFx.set_for_test(false)
	if had_file:
		var restore := FileAccess.open(ShortFx.SAVE_PATH, FileAccess.WRITE)
		restore.store_string(backup)
		restore.close()
	else:
		DirAccess.remove_absolute(ShortFx.SAVE_PATH)
