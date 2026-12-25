extends Control
## カードの固有演出(`SignatureLibrary`)を続けて再生し、どのコマに何が出たかを書き出す。
## 盤面と手は能力の実演(`CardEffectPlan`)の台本を使い、本物の対局画面をそのまま録る。
##
## `shoot.py` から起動する(固定デルタで書き出すため --write-movie と --fixed-fps を付ける):
##   godot --path . --write-movie movie.avi --fixed-fps 60 res://tools/fx_review/record.tscn
##     -- <書き出す json> <landscape|portrait> <演出:録り方> ...
## 演出は `moves/` のファイル名(hammer_effect)。録り方は own(自分)/ foe(相手)/ again(同じ対局の2回目の短縮版)。

## Godot の録画はいつもプロジェクトの設定の大きさ(1280x720)で書き出す。縦画面は別の枠で動かし、
## 時計回りに倒して映す(`shoot.py` が切り出すときに戻す)。
const PORTRAIT_SIZE := Vector2i(720, 1280)
const SETTLE_FRAMES := 30
const LEAD_FRAMES := 24
const TAIL_FRAMES := 54
## 演出が終わらない不具合があっても、次へ進む。
const WAIT_LIMIT := 420
const DECK_SEED := 1

var _screen: CardMatchScreen
var _shots: Array[Dictionary] = []


func _ready() -> void:
	theme = load("res://resources/theme/main_theme.tres")
	set_anchors_preset(Control.PRESET_FULL_RECT)
	SoundBank._sfx_volume = SoundBank.DEFAULT_SFX_VOLUME
	SoundBank.ensure_ready(self)
	var args := OS.get_cmdline_user_args()
	var portrait := args[1] == "portrait"
	ScreenOrientation.force_portrait_for_test(portrait)
	CardMatchLayout.choose(portrait)
	_screen = CardMatchScreen.new()
	_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	(_lying_frame() if portrait else self).add_child(_screen)
	_screen.apply_orientation(portrait)
	_run.call_deferred(args)


## 縦画面を動かす枠。倒した絵で画面いっぱいに映す。
func _lying_frame() -> SubViewport:
	var frame := SubViewport.new()
	frame.size = PORTRAIT_SIZE
	frame.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(frame)
	var view := Sprite2D.new()
	view.texture = frame.get_texture()
	view.rotation = PI / 2.0
	view.position = Vector2(PORTRAIT_SIZE.y, PORTRAIT_SIZE.x) / 2.0
	add_child(view)
	_screen.theme = theme
	return frame


func _run(args: PackedStringArray) -> void:
	_begin()
	await _frames(SETTLE_FRAMES)
	for request in args.slice(2):
		var item := request.get_slice(":", 0)
		var take := request.get_slice(":", 1)
		await _shoot(item, take)
		# 途中で落ちても、そこまでに録れたぶんを切り出せるように毎回書く。
		var file := FileAccess.open(args[0], FileAccess.WRITE)
		file.store_string(JSON.stringify(_shots))
		file.close()
	get_tree().quit()


func _begin() -> void:
	_screen._reset_for_new_match()
	_screen._interactive = false
	_screen._match_kind = CurrencyRules.MatchKind.NONE
	_screen.my_side = MatchState.Side.A
	_screen._begin_state(CardPresetDecks.basic(), CardPresetDecks.basic(), DECK_SEED, false)
	_screen._cpu = null


func _shoot(item: String, take: String) -> void:
	var is_entrance := item.ends_with("_entrance")
	var id := item.trim_suffix("_entrance").trim_suffix("_effect")
	var card := CardLibrary.find_by_id(id)
	SignatureLibrary.prepare(card)
	await _frames(SETTLE_FRAMES)
	for kind in _kinds(card, is_entrance):
		var shot := {"item": item, "take": take, "kind": kind, "first": -1, "last": -1}
		await _play(card, kind, is_entrance, take, shot)
		if shot["first"] >= 0:
			_shots.append(shot)
			return
	_shots.append({"item": item, "take": take, "missed": true})
	push_warning("演出が出なかった: %s:%s" % [item, take])


## 登場は場に出す段。効果は、その効果のきっかけの段から先に試す。
func _kinds(card: CardData, is_entrance: bool) -> Array[int]:
	if is_entrance:
		return [CardEffectPlan.Kind.PLAY]
	var found: Array[int] = []
	if not card.is_spell:
		for effect in card.effects:
			if effect != null and not found.has(CardEffectPlan.trigger_kind(effect.trigger)):
				found.append(CardEffectPlan.trigger_kind(effect.trigger))
	for kind in CardEffectPlan.kinds(card):
		if not found.has(kind):
			found.append(kind)
	return found


func _play(card: CardData, kind: int, is_entrance: bool, take: String, shot: Dictionary) -> void:
	_begin()
	_remember(card, take == "again")
	var side := _screen.my_side
	if take == "foe":
		side = MatchState.other_side(side)
	var actions := CardEffectPlan.stage(_screen.state, side, card, kind)
	_screen.refresh()
	shot["start"] = Engine.get_frames_drawn()
	await _watched(LEAD_FRAMES, is_entrance, shot)
	for action in actions:
		_screen._perform(action)
		await _settle(is_entrance, shot)
	await _watched(TAIL_FRAMES, is_entrance, shot)
	shot["end"] = Engine.get_frames_drawn()


## この対局でもう見たことにすると、短縮版で出る。
func _remember(card: CardData, seen: bool) -> void:
	_screen.effect_strike._seen.clear()
	_screen.effects._seen_entrances.clear()
	if seen:
		_screen.effect_strike._seen[card.id] = true
		_screen.effects._seen_entrances[card.id] = true


func _settle(is_entrance: bool, shot: Dictionary) -> void:
	await _watched(2, is_entrance, shot)
	for i in WAIT_LIMIT:
		if (
			not _screen.strike_busy()
			and not _screen.effects.placing()
			and not _showing(is_entrance)
			and not _showing(not is_entrance)
		):
			return
		await _watched(1, is_entrance, shot)


## コマを進めながら、録りたい演出が出ていた最初と最後のコマを控える。
func _watched(count: int, is_entrance: bool, shot: Dictionary) -> void:
	for i in count:
		await get_tree().process_frame
		if _showing(is_entrance):
			if int(shot.get("first", -1)) < 0:
				shot["first"] = Engine.get_frames_drawn()
			shot["last"] = Engine.get_frames_drawn()


func _showing(is_entrance: bool) -> bool:
	var strike_player: SignatureFxPlayer = _screen.effect_strike._signature
	if not is_entrance:
		return strike_player.is_playing()
	for child in _screen.get_children():
		if child is SignatureFxPlayer and child != strike_player and child.is_playing():
			return true
	return false


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame
