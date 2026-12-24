class_name PackDig
extends Control
## パックの開封(GameDesign.md 21章「開封」)。封をした砂時計を返す → 底が抜けて5つの山になる → 山を押して
## 掘り出す → 上限を超えた札は砂粒へ崩れて残高へ飛ぶ。レジェンドの見せ場は `DigLegend` が受け持つ。
##
## 抽選と保存は開く前に `PackService.open_packs()` が済ませている。ここは結果を見せるだけ。

signal closed

enum Step { IDLE, SEALED, TURNING, DIG, BUSY, DONE }

const POSE := "unearth"
const REMAIN := "残り %dパック"
const HINT := "押して返す"
const DIG_ALL := "すべて掘り出す"
const CLOSE := "閉じる"
const NEXT := "つぎのパック"
const FIRST := "はじめて"
const OWNED := "所持 %d / %d"
const DUST := "砂粒 +%d"
## 縦は指で押す高さの下限(72px)まで広げる。
const PORTRAIT_REACH := Vector2(12.0, 22.0)
const DUST_NOTE := "上限を超えたぶん"
const DUST_UNIT := "砂粒"

const VESSEL_SECONDS := 0.42
const TURN_SECONDS := 0.5
const FALL_SECONDS := 1.0
const LOOSEN_SECONDS := 0.26
const SPILL_SECONDS := 0.5
const SPILL_STAGGER := 0.05
const SINK_SECONDS := 0.6
const SWELL_SECONDS := 0.42
const CRUMBLE_WAIT := 0.25
const FLIGHT_SECONDS := 0.7
## 待つあいだに押すと、砂の落ちる速さがこの倍になる。
const HURRY := 3.0
const SPILL_GRAINS := 190
const SPILL_LIFT := 90.0
const DIG_GRAINS := 80
const DIG_SPEED := Vector2(230.0, -150.0)
const SPARK_GRAINS := 44
const CRUMBLE_GRAINS := 70
const WAX_GRAINS := 22


## 向きごとの置き場所。
class Plan:
	var foot := Vector2(640.0, 459.0)
	var tall := 348.0
	var card := 196.0
	var spots: Array[Vector2] = []
	var caption_px := 17
	var title_at := Vector2(56.0, 60.0)
	var title_px := 34
	var remain_px := 18
	var money_at := Vector2(1224.0, 48.0)
	var money_px := Vector2i(24, 15)
	var hint_at := Vector2(640.0, 560.0)
	var hint_px := 24
	var word_at := Vector2(640.0, 686.0)
	var word_px := 22
	var word_reach := SandWord.REACH
	var slab := Rect2(500.0, 648.0, 280.0, 56.0)
	var close_at := Vector2(850.0, 685.0)


## 器を、手前の砂の奥に立てる層。ショップが地形のあいだへ挟む。
var behind := Control.new()
## 空の色を替える層(レジェンド)。
var sky := Control.new()
## 地形の明るさを替える: `func(tint: Color)`。
var light: Callable:
	set(value):
		_legend.light = value
var _plan := Plan.new()
var _portrait := false
var _step := Step.IDLE
var _pack: PackDefinition
var _packs: Array = []
var _index := 0
var _counts := {}
var _dust := 0
var _vessel := SealedVessel.new()
var _piles: Array[DigPile] = []
var _pile_layer := Control.new()
var _grains := SandGrains.new()
var _words := Control.new()
var _money := SandMoney.new()
var _dig_all := SandWord.make(DIG_ALL, SandWord.On.SAND)
var _close_word := SandWord.make(CLOSE, SandWord.On.SAND)
var _slab := SandSlab.make("", Vector2(280.0, 56.0), 24, SandSlab.Kind.SMALL)
var _legend := DigLegend.new()
var _reader := CardReader.new()
var _pour: Tween


func _init() -> void:
	visible = false
	anchor_right = 1.0
	anchor_bottom = 1.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_money.unit = DUST_UNIT
	for part: Control in [behind, sky, _pile_layer, _words]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	behind.add_child(_vessel)
	_words.draw.connect(_draw_words)
	for part: CanvasItem in [
		_words, _pile_layer, _money, _dig_all, _close_word, _slab, _legend, _grains, _reader
	]:
		add_child(part)
	_legend.sky = sky


func _ready() -> void:
	gui_input.connect(_on_input)
	_dig_all.pressed.connect(_dig_rest)
	_close_word.pressed.connect(_leave)
	_slab.pressed.connect(_on_slab)


## `packs` は `PackService.open_packs()` の戻り値の "packs"。`counts_before` は開ける前の所持数(card_id → 枚数)。
func begin(pack: PackDefinition, packs: Array, counts_before: Dictionary, dust: int) -> void:
	_pack = pack
	_packs = packs
	_counts = counts_before.duplicate()
	_dust = dust
	visible = true
	behind.visible = true
	arrange(ScreenOrientation.is_portrait())
	_money.set_amount(dust, false)
	_show_pack(0)


func arrange(portrait: bool) -> void:
	_portrait = portrait
	_plan = _tall_plan() if portrait else _wide_plan()
	if _pack == null:
		return
	_money.place(_plan.money_at, _plan.money_px.x, _plan.money_px.y)
	_vessel.show_pack(_pack, _plan.tall)
	_vessel.position = _plan.foot
	for i in _piles.size():
		_piles[i].arrange(_plan.spots[i], _plan.card, _plan.caption_px, SandLand.ground_of(POSE))
	var middle := HORIZONTAL_ALIGNMENT_CENTER
	_dig_all.place(_plan.word_at, _plan.word_px, middle, _plan.word_reach)
	_close_word.place(_plan.close_at, _plan.word_px, middle, _plan.word_reach)
	_slab.custom_minimum_size = _plan.slab.size
	_slab.size = _plan.slab.size
	_slab.position = _plan.slab.position
	_slab.font_size = _plan.word_px
	_words.queue_redraw()


static func _wide_plan() -> Plan:
	var plan := Plan.new()
	for i in 5:
		plan.spots.append(Vector2(640.0 + (i - 2) * 232.0, 584.0))
	return plan


static func _tall_plan() -> Plan:
	var plan := Plan.new()
	plan.foot = Vector2(360.0, 612.0)
	plan.tall = 440.0
	plan.card = 200.0
	for i in 3:
		plan.spots.append(Vector2(360.0 + (i - 1) * 232.0, 762.0))
	for i in 2:
		plan.spots.append(Vector2(244.0 + i * 232.0, 1120.0))
	plan.caption_px = 24
	plan.title_at = Vector2(30.0, 80.0)
	plan.title_px = 44
	plan.remain_px = 24
	plan.money_at = Vector2(688.0, 64.0)
	plan.money_px = Vector2i(32, 21)
	plan.hint_at = Vector2(360.0, 740.0)
	plan.hint_px = 34
	plan.word_at = Vector2(360.0, 1240.0)
	plan.word_px = 30
	plan.word_reach = PORTRAIT_REACH
	plan.slab = Rect2(200.0, 1186.0, 320.0, 72.0)
	plan.close_at = Vector2(620.0, 1234.0)
	return plan


# ---- 1パックぶん -------------------------------------------------------------


func _show_pack(index: int) -> void:
	_index = index
	_step = Step.BUSY
	for pile in _piles:
		pile.queue_free()
	_piles.clear()
	_grains.clear()
	for part: Control in [_dig_all, _close_word, _slab]:
		part.visible = false
	var entry: Dictionary = _packs[index]
	var ids: Array = entry.get("cards", [])
	var overflow: Array = entry.get("overflow", [])
	for i in ids.size():
		_add_pile(CardLibrary.find_by_id(str(ids[i])), i < overflow.size() and bool(overflow[i]))
	arrange(_portrait)
	_vessel.seal()
	_vessel.visible = true
	_words.queue_redraw()
	SoundBank.play(SoundBank.Sfx.RISE_HEAVY)
	var tween := create_tween().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tween.tween_method(_lift_vessel, 0.0, 1.0, VESSEL_SECONDS)
	await tween.finished
	_step = Step.SEALED
	_words.queue_redraw()


func _add_pile(card: CardData, overflow: bool) -> void:
	var pile := DigPile.new(card, overflow)
	pile.visible = false
	if overflow:
		pile.caption = DUST % RarityTable.get_table().gain_of(card.rarity)
		pile.note = DUST_NOTE
	else:
		var have := int(_counts.get(card.id, 0)) + 1
		_counts[card.id] = have
		pile.caption = FIRST if have == 1 else OWNED % [have, CardOwnership.cap(card)]
	pile.pressed.connect(_on_pile.bind(pile))
	pile.aimed.connect(func(tile: CardTile) -> void: _reader.show_card(tile.card, pile.card_rect()))
	pile.left.connect(_reader.leave)
	_pile_layer.add_child(pile)
	_piles.append(pile)


## 砂の下(0)から立った姿(1)まで。
func _lift_vessel(value: float) -> void:
	_vessel.position = _plan.foot + Vector2(0.0, _plan.tall * 1.1 * (1.0 - value))


## 返して落とし、底が抜けて5つの山になる。
func _turn_vessel() -> void:
	_step = Step.TURNING
	_words.queue_redraw()
	SoundBank.play(SoundBank.Sfx.FLIP)
	_pour = create_tween()
	_pour.tween_method(_vessel.turn, 0.0, 1.0, TURN_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_IN_OUT
	)
	_pour.tween_callback(_vessel.turn.bind(1.0))
	_pour.tween_method(_vessel.fall, 0.0, 1.0, FALL_SECONDS)
	_pour.tween_callback(_break_seal)
	_pour.tween_method(_vessel.loosen, 0.0, 1.0, LOOSEN_SECONDS)
	await _pour.finished
	_spill()
	await get_tree().create_timer(SINK_SECONDS + SPILL_STAGGER * _piles.size()).timeout
	_vessel.visible = false
	_step = Step.DIG
	_dig_all.visible = true


func _break_seal() -> void:
	SoundBank.play(SoundBank.Sfx.PACK_OPEN)
	var spray := SandGrains.spray(
		WAX_GRAINS, PackSealPaint.wax_colors(), Vector2(12.0, 8.0), Vector2(0.0, -120.0)
	)
	spray.spread = Vector2(260.0, 160.0)
	spray.size = 5.0
	_grains.burst(_vessel.position + _vessel.neck(), spray)


## 底からあふれた砂が、5か所へ流れて山になる。器は手前の砂へ沈む。
func _spill() -> void:
	var from := _plan.foot - Vector2(0.0, _plan.tall * 0.16)
	var tween := create_tween().set_parallel(true)
	tween.tween_method(_vessel.spill, 0.0, 1.0, SPILL_SECONDS)
	tween.tween_method(_lift_vessel, 1.0, 0.0, SINK_SECONDS).set_ease(Tween.EASE_IN).set_trans(
		Tween.TRANS_QUAD
	)
	var sand := HourglassForms.sand_color(_pack.vessel)
	var palette := SandPalette.today()
	for i in _piles.size():
		var delay := SPILL_STAGGER * i
		var spray := SandGrains.spray(
			SPILL_GRAINS,
			[sand, palette.sand_hi, palette.sand_mid],
			Vector2(_plan.tall * 0.12, 10.0),
			Vector2.ZERO
		)
		spray.life = SPILL_SECONDS
		spray.delay = delay
		spray.size = 3.6
		_grains.stream(from, _plan.spots[i], Vector2(56.0, 8.0), SPILL_LIFT, 0.3, spray)
		_piles[i].visible = true
		_piles[i].grow(0.0)
		(
			tween
			. tween_method(_piles[i].grow, 0.0, 1.0, SPILL_SECONDS)
			. set_delay(delay + SPILL_SECONDS * 0.5)
			. set_ease(Tween.EASE_OUT)
			. set_trans(Tween.TRANS_CUBIC)
		)


# ---- 掘り出す ----------------------------------------------------------------


func _on_pile(pile: DigPile) -> void:
	if _step == Step.DIG and not pile.dug:
		_unearth(pile)


func _next_buried() -> DigPile:
	for pile in _piles:
		if not pile.dug:
			return pile
	return null


## 左から順に掘り出す(レジェンドの見せ場は省かない)。
func _dig_rest() -> void:
	if _step != Step.DIG:
		return
	_dig_all.visible = false
	var next := _next_buried()
	while next != null:
		await _unearth(next)
		next = _next_buried()


func _unearth(pile: DigPile) -> void:
	_step = Step.BUSY
	match pile.card.rarity:
		CardEnums.Rarity.LEGENDARY:
			var more := _dig_all.visible
			_dig_all.visible = false
			await _legend.show_off(pile, _piles, _grains, _portrait)
			_dig_all.visible = more
		CardEnums.Rarity.EPIC:
			SoundBank.play(SoundBank.Sfx.RISE_HEAVY)
			var tween := create_tween().set_ease(Tween.EASE_IN)
			tween.tween_method(pile.swell, 0.0, 1.0, SWELL_SECONDS)
			await tween.finished
			await _raise(pile)
		_:
			await _raise(pile)
	await pile.tell().finished
	if pile.overflow:
		await _crumble(pile)
	if _next_buried() == null:
		_finish()
	else:
		_step = Step.DIG


## 砂が左右へ払われ、札が立つ。レア以上はその色の砂粒が弾ける。
func _raise(pile: DigPile) -> void:
	SoundBank.play(SoundBank.Sfx.RISE_LIGHT)
	var palette := SandPalette.today()
	var at := pile.peak()
	for way: float in [-1.0, 1.0]:
		var spray := SandGrains.spray(
			DIG_GRAINS,
			[palette.sand_hi, palette.sand_mid, palette.sand_low],
			Vector2(26.0, 16.0),
			DIG_SPEED * Vector2(way, 1.0)
		)
		spray.spread = Vector2(190.0, 130.0)
		spray.size = 4.0
		spray.floor_y = pile.card_rect().end.y + 14.0
		_grains.burst(at + Vector2(way * 22.0, 18.0), spray)
	if pile.card.rarity != CardEnums.Rarity.COMMON:
		var hue := RarityPaint.color(pile.card.rarity)
		var spark := SandGrains.spray(
			SPARK_GRAINS, [hue, hue.lightened(0.4)], Vector2(40.0, 10.0), Vector2(0.0, -330.0)
		)
		spark.spread = Vector2(330.0, 220.0)
		spark.life = 0.9
		_grains.burst(at, spark)
	await pile.dig().finished
	SoundBank.play(SoundBank.Sfx.PLACE_LIGHT)


## 上限を超えた札が、右上から砂粒へ崩れて残高へ飛ぶ。
func _crumble(pile: DigPile) -> void:
	await get_tree().create_timer(CRUMBLE_WAIT).timeout
	var palette := SandPalette.today()
	var box := pile.card_rect()
	var from := Vector2(box.end.x - box.size.x * 0.2, box.position.y + box.size.y * 0.15)
	var to := _money.position + _money.size * 0.5
	var spray := SandGrains.spray(
		CRUMBLE_GRAINS,
		[palette.sand_hi, palette.accent],
		box.size * Vector2(0.24, 0.16),
		Vector2.ZERO
	)
	spray.life = FLIGHT_SECONDS
	SoundBank.play(SoundBank.Sfx.SETTLE)
	_grains.stream(from, to, Vector2(14.0, 6.0), box.size.y * 0.4, 0.3, spray)
	await get_tree().create_timer(FLIGHT_SECONDS).timeout
	_dust += RarityTable.get_table().gain_of(pile.card.rarity)
	_money.set_amount(_dust)


func _finish() -> void:
	_step = Step.DONE
	_dig_all.visible = false
	var left := _packs.size() - _index - 1
	_slab.label = NEXT if left > 0 else CLOSE
	_slab.visible = true
	_close_word.visible = left > 0
	_slab.queue_redraw()


func _on_slab() -> void:
	if _step != Step.DONE:
		return
	if _index < _packs.size() - 1:
		_show_pack(_index + 1)
	else:
		_leave()


func _leave() -> void:
	_step = Step.IDLE
	_reader.hide_now()
	closed.emit()


## 画面を離れたあとに、残っているものを片づける。
func put_away() -> void:
	visible = false
	behind.visible = false
	for pile in _piles:
		pile.queue_free()
	_piles.clear()


func _on_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or not button.pressed or button.button_index != MOUSE_BUTTON_LEFT:
		return
	if _step == Step.SEALED:
		_turn_vessel()
	elif _step == Step.TURNING and _pour != null and _pour.is_valid():
		_pour.set_speed_scale(HURRY)


func _draw_words() -> void:
	if _pack == null:
		return
	var palette := SandPalette.today()
	var title := _pack.display_name
	var wide := SandText.title(_words, title, _plan.title_at, _plan.title_px, palette.text)
	var left := _packs.size() - _index - 1
	if left > 0:
		var at := _plan.title_at + Vector2(wide + _plan.remain_px * 1.2, 0.0)
		SandText.line(_words, REMAIN % left, at, _plan.remain_px, palette.soft)
	if _step == Step.SEALED:
		var middle := HORIZONTAL_ALIGNMENT_CENTER
		SandText.line(_words, HINT, _plan.hint_at, _plan.hint_px, palette.ink, middle)
