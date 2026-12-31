extends "res://tools/shorts/short_film.gd"
## 紹介PV(約30秒)の本体(Architecture.md 10.20節)。**指で砂時計を返し、その1手で1ターンの勝負が決まるまでを見せる。**
## 横(`record_pv_wide.gd`)と縦(`record_pv_vertical.gd`)で同じ台本を使い、配置だけを変える。
## 対局の場面は本物の対局画面を、指(`pv_finger.gd`)が送るタッチの入力だけで動かす。
## カットの時刻・見出し・読み上げは `pv_narration.json` の `cuts`。時刻はタイトル曲の和音に合わせてある。
## `head_after` / `line_after` はカットの頭から見出し・声までの秒数、`head_px` は見出しの最後の行の大きさ。
##
## 引数: --narration=(JSON) --voice=(WAVのフォルダ) --frames=(出力先)
##   --stills=(秒,秒,…)   その時刻の絵だけを残す
##   --only=(カットのid,…) そのカットだけを動かす(対局の場面は hp から通して動かす)

const PvOverlay := preload("res://tools/pv_overlay.gd")
const PvFinger := preload("res://tools/pv_finger.gd")
const PuzzleSolver := preload("res://tools/shorts/puzzle_solver.gd")
const TITLE_SCENE := preload("res://scenes/title_screen.tscn")
const MINE := MatchState.Side.A
const FOE := MatchState.Side.B
const SONG := "res://assets/bgm/title.ogg"
## 器の絵を焼く細かさと、字を焼く細かさ。寄って映しても粗くならないよう、画面の細かさより上げておく。
const BAKE_SCALE := 3.0
const SHARPEN := 1.6
## 見出しの種類の数は、この刻みで切り捨てて言う。
const KINDS_STEP := 50
## 膨らんだ数字の丸に触れないあき。
const TAG_GAP := 24.0

## 1体だけの場面で使う枠と駒。
const SOLO_SLOT := 2
const SOLO_UNIT := "sand:4:1"
## 引ききるまでの指の動き(縮尺1の駒の上の長さ)。
const PULL := 100.0
## 冒頭は、指がここまで引いた所から始め、倒れる手前(半分)でためる。
const HEAD_PULL := 0.30
const EDGE_PULL := 0.44

## 続けて回す器と、回しきる・次へ回し始める秒数。
const VESSELS: Array[String] = [
	"stampede", "blaze", "maelstrom", "maestro", "necropolis", "lance", "dreameater", "clocktower"
]
const SPIN_LAND := 0.30
const SPIN_WIND := 0.13

## 対局の局面。相手のHPは、返したサンドの攻撃力と同じ。
const BOARD_FOE: Array[String] = ["-", "-", "guard:4:4", "shield:4:0", "colossus:5:4", "-"]
const BOARD_OWN: Array[String] = ["-", "-", "-", "sand:4:1", "maestro:1:3", "-"]
const HAND: Array[String] = ["hammer", "blaze", "phantom", "stampede"]
const MANA := 4
const HP_FOE := 4
const HP_OWN := 7
const HAMMER_SLOT := 2
const GUARD_SLOT := 2
const SHIELD_SLOT := 3
const SAND_SLOT := 3
## 駒の足元から胴までの高さ(縮尺1)。指はここを触る。
const BODY := 74.0

var ink: PvOverlay
var finger: PvFinger

var _cuts: Array = []
var _only: PackedStringArray = []
var _stills: Array[float] = []
var _now := 0.0
var _rolling := false
var _world := CanvasLayer.new()
## 1体だけの場面と、対局の場面。砂丘は配置ごとに焼かれるため、画面を分けて両方とも先に用意する。
var _solo: CardMatchScreen
var _board: CardMatchScreen
var _board_layout: ShortLayout
var _title: TitleScreen
var _song := AudioStreamPlayer.new()
## いまの映し方(中央の点と倍率)と、その動き。
var _shot := Vector3.ZERO
var _move: Tween


func _parse_args() -> void:
	var voice_dir := ""
	var path := "res://tools/pv_narration.json"
	for arg in OS.get_cmdline_user_args():
		var value := arg.get_slice("=", 1)
		match arg.get_slice("=", 0):
			"--voice":
				voice_dir = value
			"--frames":
				_frames_dir = value
			"--narration":
				path = value
			"--only":
				_only = value.split(",")
			"--stills":
				for at in value.split_floats(","):
					_stills.append(at)
	script_data = whole(JSON.parse_string(FileAccess.get_file_as_string(path)))
	_cuts = script_data["cuts"]
	for i in _cuts.size():
		var file := voice_dir.path_join("%02d.wav" % i)
		_voices.append(
			AudioStreamWAV.load_from_file(file) if FileAccess.file_exists(file) else null
		)
	if _frames_dir != "":
		DirAccess.make_dir_recursive_absolute(_frames_dir)


func _start_audio() -> void:
	super._start_audio()
	SoundBank._apply_bus_volume(SoundBank.BGM_BUS, SoundBank.DEFAULT_BGM_VOLUME * _song_level())
	_song.stream = load(SONG)
	_song.bus = SoundBank.BGM_BUS
	_song.volume_db = MusicPlayer.TRACK_GAIN_DB[MusicPlayer.Track.TITLE]
	add_child(_song)


func _build_stage() -> void:
	# 器の絵は窓の細かさで焼かれる(`ScreenOrientation.pixel_scale()`)ため、窓の側だけを細かくしておく。
	get_tree().root.content_scale_factor = BAKE_SCALE
	ScreenOrientation.force_portrait_for_test(_portrait())
	_choose(_solo_layout())
	var room := Vector2(_stage_size())
	_stage = SubViewport.new()
	_stage.size = _frame_size()
	_stage.size_2d_override = _stage_size()
	_stage.size_2d_override_stretch = true
	_stage.oversampling_override = _frame_size().x / room.x * SHARPEN
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	_stage.add_child(_world)
	_solo = CardMatchScreen.new()
	_board = CardMatchScreen.new()
	_title = TITLE_SCENE.instantiate()
	finger = PvFinger.new(_stage)
	ink = PvOverlay.new()
	overlay = ink
	for screen: Control in [_solo, _board, _title, finger]:
		screen.size = room
		_world.add_child(screen)
	var front := CanvasLayer.new()
	front.layer = _world.layer + 1
	_stage.add_child(front)
	ink.size = room
	front.add_child(ink)
	_frame(_shots()["board"])
	for screen: CardMatchScreen in [_solo, _board]:
		screen._outcome = QuietOutcome.new(screen)
		screen._finale = QuietFinale.new(screen)
	var preview := TextureRect.new()
	preview.texture = _stage.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(preview)


func _process(delta: float) -> void:
	super._process(delta)
	# 決着の一撃は時間の流れを落とすが、曲と絵は同じ速さで進むため、落とす前の長さで数える。
	if _rolling:
		_now += delta / Engine.time_scale


## 指で引いている間に別の窓へ移ると、引く操作がそこで切れ、台本どおりの手にならない。
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT and _rolling and finger._down:
		abort("撮影中に別の窓へ移りました。何も触らずに撮り直してください")


## 撮影をやめる。動画は書き出されない。
func abort(reason: String) -> void:
	push_error(reason)
	get_tree().quit(1)


func _film() -> void:
	await _prepare()
	for i in _cuts.size():
		var cut: Dictionary = _cuts[i]
		if not _wants(cut["id"]):
			continue
		if _rolling:
			await until(cut["at"])
		await call("_cut_" + cut["id"], i, float(cut["at"]))
	var last: String = _cuts[-1]["id"]
	await until(_seconds() if _wants(last) else _end_of(_only[-1]))


## 砂丘・札・器の絵は出してから数コマかけて焼かれるため、使う画面をひと通り出して控えを作っておく。
func _prepare() -> void:
	_show_only(_title)
	_title.settle()
	await _warm_up()
	# 題字の出る動きを最後まで流す。途中で隠すと、題字の場面の頭で続きが動き、濃い題字が2コマ出る。
	await wait(TitleScreen.INTRO_SECONDS)
	await _prepare_match()
	_stand_solo(SOLO_UNIT)
	for id in VESSELS:
		_put_solo(CardLibrary.find_by_id(id), 1, 1)
		await get_tree().process_frame
	await StillBaker.finish()


func _prepare_match() -> void:
	_stand_match()
	await _warm_up()
	await StillBaker.finish()


func _wants(id: String) -> bool:
	return _only.is_empty() or id in _only


## 1本の長さ。
func _seconds() -> float:
	return float(script_data["seconds"])


func _end_of(id: String) -> float:
	for i in _cuts.size() - 1:
		if _cuts[i]["id"] == id:
			return float(_cuts[i + 1]["at"])
	return _seconds()


## 曲の時刻まで待つ。
func until(at: float) -> void:
	while _now < at:
		await get_tree().process_frame


## 最初に呼ばれた所から、時計・曲・画像を始める。
func _roll(at: float) -> void:
	if _rolling:
		return
	_rolling = true
	_now = at
	_song.play(at)
	var left := _seconds() - float(script_data["fade"]) - at
	create_tween().tween_callback(_fade_song).set_delay(maxf(left, 0.0))
	if _stills.is_empty():
		_capturing = true
	if _frames_dir != "":
		var file := FileAccess.open(_frames_dir.path_join("start.txt"), FileAccess.WRITE)
		file.store_string(str(_frame_index))
		file.close()


func _fade_song() -> void:
	create_tween().tween_property(_song, "volume_db", -60.0, float(script_data["fade"]))


func _on_frame_drawn() -> void:
	super._on_frame_drawn()
	while not _stills.is_empty() and _rolling and _now >= _stills[0]:
		var file := _frames_dir.path_join("%05.2f.png" % _stills.pop_front())
		_stage.get_texture().get_image().save_png(file)


## 見出しと読み上げを始める。
func _open(index: int) -> void:
	var cut: Dictionary = _cuts[index]
	_show_head(cut)
	ink.tags = []
	_speak(index)


## 当たった所で出す見出し。決着は時間の流れを落とすため、薄くから始めずにすぐ出す。
func _snap_head(cut: Dictionary) -> void:
	ink.head = []
	_show_head(cut)


func _show_head(cut: Dictionary) -> void:
	if cut.has("head_after"):
		await until(float(cut["at"]) + float(cut["head_after"]))
	headline(cut["head"], int(cut.get("head_px", STRONG_PX)))


## 撮り始める前と、前の行を言い終える前には読まない。
func _speak(index: int) -> void:
	var voice := _voices[index]
	if voice == null:
		return
	while not _rolling:
		await get_tree().process_frame
	await until(maxf(float(_cuts[index]["at"]) + float(_cuts[index]["line_after"]), _voice_ends))
	_voice_ends = _now + voice.get_length() + LINE_GAP
	_voice_player.stream = voice
	_voice_player.play()


# --- 向きごとに変えるもの ------------------------------------------------------


func _portrait() -> bool:
	return true


func _frame_size() -> Vector2i:
	return FRAME_SIZE


func _stage_size() -> Vector2i:
	return STAGE_SIZE


func _song_level() -> float:
	return BGM_LEVEL


## 1体だけを大きく見せる配置と、対局の配置。
func _solo_layout() -> ShortLayout:
	return ShortLayout.new()


func _match_layout() -> ShortLayout:
	return ShortLayout.new()


## 場面ごとの映し方。中央の点(x, y)と倍率(z)。
func _shots() -> Dictionary:
	return {}


## 対局の場面で、配置を当てた後に直すもの。
func _dress_match() -> void:
	pass


# --- カット ---------------------------------------------------------------------


## 1. 指で手前へ引いて返し、もう一度引いて戻す。2つの数字が入れ替わる。
func _cut_flip(index: int, at: float) -> void:
	_stand_solo(SOLO_UNIT)
	_open(index)
	_tag_stats(view_at(MINE, SOLO_SLOT))
	await _warm_up()
	var grab := _body(false, SOLO_SLOT)
	var full := grab + Vector2(0.0, PULL * finger.reach)
	finger.appear(grab)
	finger.press()
	await finger.glide(grab.lerp(full, HEAD_PULL), 0.3)
	await wait(0.2)
	_roll(at)
	await finger.glide(grab.lerp(full, EDGE_PULL), 0.95)
	await finger.glide(full, 0.80)
	finger.release()
	finger.leave()
	await until(at + 2.80)
	var unit: CardInstance = match_screen.state.board[MINE][SOLO_SLOT]
	unit.flipped_this_turn = false
	finger.appear(grab)
	await until(at + 3.0)
	finger.press()
	await finger.glide(full, 0.62)
	finger.release()
	finger.leave()
	await until(_end_of("flip") - SPIN_WIND)
	_spin(0.0, 0.5, SPIN_WIND)


## 2. 回転を止めずに、器だけを次々に替える。
func _cut_vessels(index: int, at: float) -> void:
	var kinds := CardLibrary.all_cards().size()
	if not str(kinds - kinds % KINDS_STEP) in _cuts[index]["head"]:
		push_error("見出しの数が、いまのカード数(%d)と合いません" % kinds)
	if not _rolling:
		_stand_solo(SOLO_UNIT)
		await _warm_up()
	var step := (_end_of("vessels") - at) / VESSELS.size()
	for i in VESSELS.size():
		await until(at + step * i)
		var card := CardLibrary.find_by_id(VESSELS[i])
		var most := card.total_sand - 1
		_put_solo(card, most, 1)
		if i == 0:
			_open(index)
		_roll(at)
		var view := view_at(MINE, SOLO_SLOT)
		view.stats.show_turned(true)
		SoundBank.play(SoundBank.Sfx.FLIP)
		_spin(0.5, 1.0, SPIN_LAND)
		await until(at + step * i + SPIN_LAND)
		_put_solo(card, 1, most)
		view.stats.show_turned(false)
		if i < VESSELS.size() - 1:
			await until(at + step * (i + 1) - SPIN_WIND)
			_spin(0.0, 0.5, SPIN_WIND)


## 3. 本物の対局画面。相手のHPから引いて、局面の全部を見せる。
func _cut_hp(index: int, at: float) -> void:
	_enter_match()
	_open(index)
	_frame(_shots()["hp"])
	if not _rolling:
		await _warm_up()
	_roll(at)
	await until(at + 0.45)
	_look("board", 1.2)


## 4. 札を持ち上げ、くぼみの上で器に替え、そのまま守りを狙って離す。
func _cut_hammer(index: int, at: float) -> void:
	_open(index)
	_look("hammer", 0.8)
	finger.appear(match_screen.hand_card_center(HAND.find("hammer")))
	await until(at + 0.22)
	finger.press()
	await finger.glide(_body(false, HAMMER_SLOT), 0.70)
	await wait(0.18)
	_look("aim", 0.8)
	await finger.glide(_body(true, GUARD_SLOT), 0.60)
	await wait(0.41)
	finger.release()
	finger.leave()


## 5. 反転権の粒をつまんで、攻撃力0の守りへ落とす。
func _cut_shield(index: int, at: float) -> void:
	_open(index)
	_look("shield", 0.6)
	await settle()
	finger.appear(_grain())
	await until(at + 0.42)
	finger.press()
	await finger.glide(_body(true, SHIELD_SLOT), 0.90)
	await wait(0.35)
	_look("crack", 0.8)
	await wait(0.33)
	finger.release()
	finger.leave()


## 6. サンドを引いて返す。
func _cut_sand(index: int, at: float) -> void:
	_open(index)
	_look("sand", 0.75)
	var grab := _body(false, SAND_SLOT)
	await settle()
	finger.appear(grab)
	await until(at + 0.35)
	finger.press()
	await finger.glide(grab + Vector2(0.0, PULL), 0.80)
	finger.release()
	finger.leave()


## 7. サンドを相手のHPへ引いて離す。当たった所で、割れる溝へ寄る。
func _cut_win(index: int, at: float) -> void:
	_open(index)
	_look("win", 0.7)
	await settle()
	var grab := _body(false, SAND_SLOT)
	finger.appear(grab)
	await until(at + 0.35)
	finger.press()
	await finger.glide(_foe_hp(), 0.75)
	await wait(0.50)
	finger.release()
	finger.leave()
	_look("end", 1.0)


## 8. タイトル画面。砂時計が最後にもう一度返る。
func _cut_title(index: int, at: float) -> void:
	_show_only(_title)
	_frame(_shots()["board"])
	_title.settle()
	_title.start_label.visible = false
	_title.account_button.visible = false
	_title._play_intro()
	_open(index)
	ink.head = []
	ink.hp_alpha = 0.0
	ink.ending = ["ブラウザで無料で遊べます", "unityroom.com/games/sunadokei_arena"]
	_roll(at)
	create_tween().tween_property(ink, "ending_alpha", 1.0, 0.4).set_delay(0.7)
	await until(at + 1.85)
	_title._glass.turn_over()


# --- 場面の部品 ------------------------------------------------------------------


## 隠した画面は止めておく(札の並びは、いまの配置を毎コマ読んで動くため)。
func _show_only(shown: Control) -> void:
	for screen: Control in [_solo, _board, _title]:
		screen.visible = screen == shown
		screen.process_mode = PROCESS_MODE_INHERIT if screen == shown else PROCESS_MODE_DISABLED


func _choose(made: ShortLayout) -> void:
	layout = made
	if _portrait():
		CardMatchLayout._portrait = made
	else:
		CardMatchLayout._landscape = made
	CardMatchLayout.choose(_portrait())


## 配置を当て、宣伝では見せない部品(直前の手・メニュー・版の字)を消す。
func _apply(made: ShortLayout) -> void:
	_choose(made)
	for band: MatchInfoBand in [match_screen._foe_bar, match_screen._own_bar]:
		band.reset()
	CardMatchArrange.apply(match_screen)
	_hide_chrome()


func _stand_solo(row: String) -> void:
	match_screen = _solo
	_show_only(_solo)
	new_state()
	var state := match_screen.state
	for side in [MINE, FOE]:
		state.hand[side] = []
	var rows: Array[String] = []
	rows.resize(SOLO_SLOT + 1)
	rows.fill("-")
	rows[SOLO_SLOT] = row
	PuzzleSolver._place(state, MINE, rows)
	state.current_turn = MINE
	var made := _solo_layout()
	made.own_slots = [SOLO_SLOT]
	finger.reach = made.piece_scale
	_apply(made)
	_place_bands()
	match_screen._foe_bar.modulate.a = 0.0
	ink.hp_alpha = 0.0
	ink.in_match = false
	_hide_empty(match_screen._foe_slots, [])
	_hide_empty(match_screen._own_slots, [SOLO_SLOT])
	show_state()


## 用意しておいた対局の場面を出す。
func _enter_match() -> void:
	match_screen = _board
	_show_only(_board)
	_choose(_board_layout)
	finger.reach = 1.0
	ink.in_match = true
	ink.hp_alpha = 1.0


## 1体だけの場面の器を替える。
func _put_solo(card: CardData, health: int, attack: int) -> void:
	var unit := CardInstance.new(card)
	unit.health = health
	unit.attack = attack
	unit.summoned_this_turn = false
	match_screen.state.board[MINE][SOLO_SLOT] = unit
	var view := view_at(MINE, SOLO_SLOT)
	view.art_layer.turn = 0.0
	show_state()
	view.note_hidden = true


## 1体だけの場面のガラスを、半回転に対する割合で回す。
func _spin(from: float, to: float, seconds: float) -> void:
	var art := view_at(MINE, SOLO_SLOT).art_layer
	var turn := func(k: float) -> void: art.turn = PI * k
	turn.call(from)
	var tween := create_tween()
	if to < 1.0:
		tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	else:
		tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_method(turn, from, to, seconds)


func _stand_match() -> void:
	match_screen = _board
	_show_only(_board)
	new_state()
	_fill_board(match_screen.state)
	_board_layout = _match_layout()
	_apply(_board_layout)
	match_screen._stage.rail.visible = true
	_dress_match()
	show_state()


func _fill_board(state: MatchState) -> void:
	PuzzleSolver._place(state, MINE, BOARD_OWN)
	PuzzleSolver._place(state, FOE, BOARD_FOE)
	state.hand[MINE] = HAND.map(func(id: String) -> CardData: return CardLibrary.find_by_id(id))
	state.mana[MINE] = MANA
	state.max_mana[MINE] = MANA
	state.mana[FOE] = MANA
	state.max_mana[FOE] = MANA
	state.hp[FOE] = HP_FOE
	state.hp[MINE] = HP_OWN
	state.current_turn = MINE
	# 隣のマエストロは、もう攻撃を終えている。
	(state.board[MINE][SAND_SLOT + 1] as CardInstance).attacks_this_turn = 1


## 駒の胴。指が触る所。
func _body(foe: bool, slot: int) -> Vector2:
	return layout.slot_foot(foe, slot) - Vector2(0.0, BODY * layout.row_scale(foe))


## つまむ反転権の粒。
func _grain() -> Vector2:
	var dots := match_screen._flip_right.dots_rect()
	return Vector2(dots.position.x + dots.size.x * 0.25, dots.get_center().y)


func _foe_hp() -> Vector2:
	return match_screen.foe_bar.hp_badge_global_center()


## 相手のHPの表示が `value` になるまで待つ(当たった瞬間に替わる)。
func until_foe_hp(value: int) -> void:
	while match_screen.foe_bar._hp.hp != value:
		await get_tree().process_frame


## 駒の数字に「攻撃力」「体力」を添える。
func _tag_stats(view: CardView) -> void:
	var gap := Vector2(CardView.STAT_RADIUS * view.stat_scale + TAG_GAP, 0.0)
	var place := _world.transform * view.get_transform()
	ink.tags = [
		["攻撃力", place * (view.stats.at(false) - gap), true],
		["体力", place * (view.stats.at(true) + gap), false],
	]


# --- カメラ ---------------------------------------------------------------------


func _look(shot: String, seconds: float) -> void:
	if _move != null and _move.is_valid():
		_move.kill()
	var from := _shot
	var to: Vector3 = _shots()[shot]
	var step := func(k: float) -> void:
		var at := from.lerp(to, k)
		_frame(Vector3(at.x, at.y, from.z * pow(to.z / from.z, k)))
	_move = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_move.tween_method(step, 0.0, 1.0, seconds)


## 画面の外は映さない。
func _frame(shot: Vector3) -> void:
	_shot = shot
	var room := Vector2(_stage_size())
	var half := room * 0.5 / shot.z
	var center := Vector2(shot.x, shot.y).clamp(half, room - half)
	var view := Transform2D(0.0, Vector2.ONE * shot.z, 0.0, room * 0.5 - center * shot.z)
	_world.transform = view
	finger.view = view
	ink.camera = view
