extends Control
## ショート(縦長・1080x1920)の撮影の土台(Architecture.md 10.20節)。
## **本物の対局画面(`CardMatchScreen`)を、配置だけショート用に替えて動かす。**空に見出し、奥と手前の
## 砂丘に駒、その下の板に読み上げの字幕を置く。駒の動き・固有の演出・音・ルールはゲームのものがそのまま出る。
##
## 台本は `make_short.py` が組み、--narration=(JSON) --voice=(WAVのフォルダ) --frames=(画像の出力先) で渡す。
## 継ぐ側は `_film()` に1本ぶんの流れを書く。

const Overlay := preload("res://tools/shorts/short_overlay.gd")
const FRAME_SIZE := Vector2i(1080, 1920)
const STAGE_SIZE := Vector2i(720, 1280)
const POSE_PATH := "res://tools/shorts/short_pose.tres"
const FRAME_QUALITY := 0.96
## 画像を裏で書き出す数の上限。
const SAVES_AT_ONCE := 6
const BGM_LEVEL := 0.35

## 駒の足元の高さと、並べる幅。
const FOE_FOOT_Y := 560.0
const OWN_FOOT_Y := 828.0
const ROW := Vector2(24.0, 696.0)
const MAX_PITCH := 220.0
const MAX_PIECE_SCALE := 1.62
## 縮尺1の駒が占める幅(となりと触れない間隔)。
const PIECE_WIDTH := 96.0
const STAT_SCALE := 0.86
const LABEL_SCALE := 0.94
## 手札は手前の砂丘の左端へ立てる。
const HAND_AT := Vector2(30.0, 688.0)
const HAND_SCALE := 1.3
const HAND_STEP := 60.0
const HAND_GAP := 14.0
## 板の境(手番の板は出さない。上下の砂丘を分ける高さとしてだけ使う)。
const BORDER := Rect2(0, 606, 720, 60)
const HP_AT := Vector2(170, 328)
const HP_PX := 58
const HP_RIGHT := 560.0
const HP_AREA := Rect2(0, 290, 720, 96)
## 画面の外。使わない部品と、山札・墓地の砂の行き先。
const AWAY := Vector2(-2400, -2400)
const GRAVE_RIGHT := 1040.0

const SETTLE_LIMIT := 8.0
const LINE_GAP := 0.08
## 見出しの行の大きさと、2行以上のときの最後の行の大きさ。
const ROW_PX := 84
const STRONG_PX := 104
## 音声が無いとき(試し撮り)の1行の長さ。
const SILENT_LINE := 2.4
## カメラの寄り。
const CAMERA_SECONDS := 0.4
const PIECE_CENTER := 76.0
## 寄っている間、駒が字幕の板に掛からないよう持ち上げる量。
const CAMERA_LIFT := 34.0

var match_screen: CardMatchScreen
var overlay: Overlay
var layout: ShortLayout
var script_data: Dictionary = {}
## 駒の大きさの上限と、奥と手前の駒の足元の高さ。背の高い器が縦に並ぶときに台本から変える。
var piece_limit := MAX_PIECE_SCALE
var foe_foot_y := FOE_FOOT_Y
var own_foot_y := OWN_FOOT_Y

var _stage: SubViewport
var _voice_player: AudioStreamPlayer
var _voices: Array[AudioStream] = []
var _voice_ends := 0.0
var _clock := 0.0
var _frames_dir := ""
var _frame_index := 0
var _capturing := false
## 書き出し中の [仕事の番号, 画像]。画像は書き終わるまでここで持つ(Callable は参照を持たないため)。
var _saves: Array[Array] = []


## 使う枠だけを、間を空けずに中央へ並べる配置。
class ShortLayout:
	extends CardMatchLayout

	var foe_slots: Array = []
	var own_slots: Array = []
	## 相手の列だけを別の大きさにするときの縮尺。0なら `piece_scale` から決まる。
	var foe_scale := 0.0

	func _init() -> void:
		var base := CardMatchLayout._make_portrait()
		for entry in base.get_property_list():
			if int(entry["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
				set(entry["name"], base.get(entry["name"]))

	func row_scale(opponent: bool) -> float:
		return foe_scale if opponent and foe_scale > 0.0 else super.row_scale(opponent)

	func slot_foot(opponent: bool, slot: int) -> Vector2:
		var used := foe_slots if opponent else own_slots
		var place := used.find(slot)
		if place < 0:
			return AWAY
		var first := foe_foot if opponent else own_foot
		return first + Vector2(place * row_pitch(opponent), 0.0)


## 戦績・砂金・リプレイを書かない後始末。
class QuietOutcome:
	extends CardMatchOutcome

	func finish(_kind: int, _deck: Array) -> MatchReward:
		return MatchReward.new()


## 溝が割れるところまでを見せ、結果の画面は出さない。
class QuietFinale:
	extends CardMatchFinale

	func _show_close() -> void:
		pass


func _ready() -> void:
	_parse_args()
	_start_audio()
	_build_stage()
	RenderingServer.frame_post_draw.connect(_on_frame_drawn)
	await _warm_up()
	await _film()
	_capturing = false
	_finish_saves(0)
	get_tree().quit()


## 1本ぶんの流れ。撮り始める所で `begin_capture()` を呼ぶ。
func _film() -> void:
	pass


func _process(delta: float) -> void:
	_clock += delta


func _parse_args() -> void:
	var voice_dir := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--voice="):
			voice_dir = arg.trim_prefix("--voice=")
		elif arg.begins_with("--frames="):
			_frames_dir = arg.trim_prefix("--frames=")
		elif arg.begins_with("--narration="):
			var path := arg.trim_prefix("--narration=")
			script_data = whole(JSON.parse_string(FileAccess.get_file_as_string(path)))
	for i in script_data["lines"].size():
		var path := voice_dir.path_join("%02d.wav" % i)
		_voices.append(AudioStreamWAV.load_from_file(path) if voice_dir != "" else null)
	if _frames_dir != "":
		DirAccess.make_dir_recursive_absolute(_frames_dir)


## 音量はプレイヤーの設定ではなく既定値で鳴らす。
func _start_audio() -> void:
	SoundBank._sfx_volume = SoundBank.DEFAULT_SFX_VOLUME
	SoundBank._bgm_volume = SoundBank.DEFAULT_BGM_VOLUME
	SoundBank.ensure_ready(self)
	SoundBank._apply_bus_volume(SoundBank.BGM_BUS, SoundBank.DEFAULT_BGM_VOLUME * BGM_LEVEL)
	_voice_player = AudioStreamPlayer.new()
	add_child(_voice_player)


func _build_stage() -> void:
	ScreenOrientation.force_portrait_for_test(true)
	layout = ShortLayout.new()
	CardMatchLayout._portrait = layout
	CardMatchLayout.choose(true)
	_stage = SubViewport.new()
	_stage.size = FRAME_SIZE
	_stage.size_2d_override = STAGE_SIZE
	_stage.size_2d_override_stretch = true
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_stage)
	match_screen = CardMatchScreen.new()
	match_screen.size = Vector2(STAGE_SIZE)
	_stage.add_child(match_screen)
	match_screen._outcome = QuietOutcome.new(match_screen)
	match_screen._finale = QuietFinale.new(match_screen)
	overlay = Overlay.new()
	overlay.size = Vector2(STAGE_SIZE)
	_stage.add_child(overlay)
	var preview := TextureRect.new()
	preview.texture = _stage.get_texture()
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(preview)


## 砂丘の絵とシェーダーがそろうまで待つ(撮り始めのコマが欠けないように)。
func _warm_up() -> void:
	for i in 8:
		await get_tree().process_frame


# --- 局面 -------------------------------------------------------------------


## 空の局面を作る。CPUも持ち時間も持たず、戦績へは何も書かない。
func new_state() -> void:
	match_screen._reset_for_new_match()
	match_screen._cpu = null
	match_screen._match_kind = CurrencyRules.MatchKind.NONE
	match_screen.my_side = MatchState.Side.A
	# 手番の知らせの音は鳴らさない。
	match_screen._interactive = false
	match_screen._begin_state(CardPresetDecks.basic(), CardPresetDecks.basic(), 1, false)
	match_screen._interactive = true
	match_screen._hand.fade(true, 0.0)
	# 前の局面の砂と、画面の外へ置く前の帯が散らした砂を残さない。
	match_screen._stage.tools.grains.clear()


## 使う枠だけが大きく収まるよう、駒と手札の置き場所を決める。
func arrange(foe_slots: Array, own_slots: Array, hand_count: int) -> void:
	var own_row := ROW
	if hand_count > 0:
		var hand_width := CardView.HAND_SIZE_PX.x * HAND_SCALE + HAND_STEP * (hand_count - 1)
		own_row.x = HAND_AT.x + hand_width + HAND_GAP
		layout.hand_area = Rect2(HAND_AT, Vector2(hand_width, 0.0))
	layout.hand_fan = false
	layout.hand_top = HAND_AT.y
	layout.hand_scale = HAND_SCALE
	layout.foe_slots = foe_slots
	layout.own_slots = own_slots
	layout.foe_slots.sort()
	layout.own_slots.sort()
	layout.foe_pitch = _pitch(foe_slots, ROW)
	layout.own_pitch = _pitch(own_slots, own_row)
	var narrow := minf(layout.foe_pitch, layout.own_pitch)
	layout.piece_scale = minf(piece_limit, narrow / PIECE_WIDTH)
	layout.foe_foot = Vector2(_first_x(foe_slots, ROW, layout.foe_pitch), foe_foot_y)
	layout.own_foot = Vector2(_first_x(own_slots, own_row, layout.own_pitch), own_foot_y)
	layout.stat_scale = STAT_SCALE
	layout.label_scale = LABEL_SCALE
	layout.rail_rect = BORDER
	layout.pose_path = POSE_PATH
	# 作った局面の体力を、前の値からの増減として見せない。
	match_screen._foe_bar.reset()
	match_screen._own_bar.reset()
	layout.reveal_center = Vector2(STAGE_SIZE.x * 0.5, OWN_FOOT_Y - 200.0)
	CardMatchArrange.apply(match_screen)
	_place_bands()
	_hide_chrome()
	_hide_empty(match_screen._foe_slots, foe_slots)
	_hide_empty(match_screen._own_slots, own_slots)


static func _pitch(slots: Array, row: Vector2) -> float:
	return minf(MAX_PITCH, (row.y - row.x) / maxi(slots.size(), 1))


static func _first_x(slots: Array, row: Vector2, pitch: float) -> float:
	return (row.x + row.y) * 0.5 - (slots.size() - 1) * 0.5 * pitch


## 相手の帯はHPだけを残し、名前・マナ・山札は画面の外へ置く。
func _place_bands() -> void:
	var palette := SandPalette.today()
	for foe: bool in [true, false]:
		var plan := MatchBandPlan.new()
		plan.area = HP_AREA if foe else Rect2(AWAY, HP_AREA.size)
		plan.hp_at = HP_AT if foe else AWAY
		plan.hp_font = HP_PX
		plan.hp_right = HP_RIGHT if foe else AWAY.x + HP_RIGHT
		plan.icon_at = AWAY
		plan.icon_radius = 1.0
		plan.title_at = AWAY
		plan.title_font = SandText.MIN_PX
		plan.name_at = AWAY
		plan.name_font = SandText.MIN_PX
		plan.mana_at = AWAY
		plan.mana_font = SandText.MIN_PX
		plan.mana_room = HP_AREA.size.x
		plan.piles_at = Vector2(GRAVE_RIGHT, FOE_FOOT_Y if foe else OWN_FOOT_Y)
		plan.piles_font = SandText.MIN_PX
		plan.emote_at = AWAY
		var band: MatchInfoBand = match_screen._foe_bar if foe else match_screen._own_bar
		band.place(plan, palette.text, palette.soft)
		# マナは見せないため、粒がともる・払うときの砂も出さない。
		band._mana.grains = null


func _hide_chrome() -> void:
	match_screen._stage.rail.visible = false
	for part: CanvasItem in [
		match_screen._history,
		match_screen._status,
		match_screen._feed,
		match_screen._damage_assist,
		match_screen._flip_button,
		match_screen._back_button,
		match_screen._menu._button,
	]:
		part.modulate.a = 0.0


## 使わない枠の窪みを隠す。駒の下の一言は字幕の板に掛かるため出さない。
func _hide_empty(views: Array[CardView], used: Array) -> void:
	for i in views.size():
		views[i].visible = i in used
		views[i].note_hidden = true


## 作った局面を画面へ出す。
func show_state() -> void:
	match_screen.refresh()
	# 札は次のコマで置かれるため、作ったコマのうちに置いておく(左上に1コマ出るのを防ぐ)。
	match_screen._hand._process(0.0)


## いま場に見えている駒。`rise_changed()` へ渡して、変わった駒だけを立たせる。
func standing() -> Array:
	var state := match_screen.state
	if state == null:
		return []
	var made := []
	for side in [MatchState.Side.A, MatchState.Side.B]:
		for unit: CardInstance in state.board[side]:
			made.append([unit.data.id, unit.attack, unit.health] if unit != null else [])
	return made


## 前の局面(`standing()`)から変わった駒を、砂の中から立たせる。
func rise_changed(before: Array) -> void:
	var after := standing()
	for i in after.size():
		var view := view_at(i / MatchState.BOARD_SIZE, i % MatchState.BOARD_SIZE)
		if after[i] != before[i] and view.card != null:
			view.motion.play_land(CardUnitFx.weight_for_cost(view.card.cost))


func view_at(side: int, slot: int) -> CardView:
	return match_screen.view_at(side, slot)


## 手を指す。演出の終わりは `settle()` で待つ。
func perform(action: Dictionary) -> void:
	match_screen._perform(action)


func settle() -> void:
	var limit := _clock + SETTLE_LIMIT
	await get_tree().process_frame
	while _clock < limit and (match_screen.strike_busy() or match_screen.effects.placing()):
		await get_tree().process_frame


# --- 字と声とカメラ ---------------------------------------------------------


func wait(seconds: float) -> void:
	if seconds > 0.0:
		await get_tree().create_timer(seconds).timeout


## `index` 行目を読み上げて字幕に出す。言い終わりは `said()` で待つ。
func say(index: int) -> void:
	overlay.set_caption(script_data["lines"][index])
	var voice := _voices[index]
	_voice_ends = _clock + SILENT_LINE
	if voice != null:
		_voice_player.stream = voice
		_voice_player.play()
		_voice_ends = _clock + voice.get_length()


func said(gap := LINE_GAP) -> void:
	await wait(_voice_ends + gap - _clock)


## 見出し。改行で分け、最後の行を大きく強調する。
func headline(text: String, strong_px := STRONG_PX) -> void:
	var rows := text.split("\n")
	var made := []
	for i in rows.size():
		var last := i == rows.size() - 1
		made.append([rows[i], strong_px if last and rows.size() > 1 else ROW_PX, last])
	overlay.set_head(made)


func look_at_piece(view: CardView, zoom: float) -> void:
	var at := view.get_transform() * Vector2(CardView.BOARD_SIZE_PX.x * 0.5, PIECE_CENTER)
	_move_camera(at, zoom, -CAMERA_LIFT)


func look_back() -> void:
	_move_camera(match_screen.pivot_offset, 1.0, 0.0)


func _move_camera(at: Vector2, zoom: float, lift: float) -> void:
	match_screen.pivot_offset = at
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tween.tween_property(match_screen, "scale", Vector2.ONE * zoom, CAMERA_SECONDS)
	tween.parallel().tween_property(match_screen, "position:y", lift, CAMERA_SECONDS)
	var alpha := 1.0 if zoom <= 1.0 else 0.0
	tween.parallel().tween_property(match_screen._foe_bar, "modulate:a", alpha, CAMERA_SECONDS)
	tween.parallel().tween_property(overlay, "hp_alpha", alpha, CAMERA_SECONDS)


# --- 撮る -------------------------------------------------------------------


## ここから画像を残す。始まりの番号を <frames>/start.txt へ書く(結合で音声の頭を揃えるため)。
func begin_capture() -> void:
	MusicPlayer.ensure_ready(self)
	MusicPlayer.notify_user_gesture()
	MusicPlayer.play(MusicPlayer.Track.MATCH)
	_capturing = true
	if _frames_dir == "":
		return
	var file := FileAccess.open(_frames_dir.path_join("start.txt"), FileAccess.WRITE)
	file.store_string(str(_frame_index))
	file.close()


func _on_frame_drawn() -> void:
	if _capturing and _frames_dir != "":
		var image := _stage.get_texture().get_image()
		var path := _frames_dir.path_join("%05d.jpg" % _frame_index)
		_finish_saves(SAVES_AT_ONCE - 1)
		var task := WorkerThreadPool.add_task(image.save_jpg.bind(path, FRAME_QUALITY))
		_saves.append([task, image])
	_frame_index += 1


func _finish_saves(left: int) -> void:
	while _saves.size() > left:
		WorkerThreadPool.wait_for_task_completion(_saves.pop_front()[0])


## JSONを通ると整数が小数になるため、整数へ戻す。
static func whole(value: Variant) -> Variant:
	if value is float and is_equal_approx(value, roundf(value)):
		return int(value)
	if value is Array:
		return value.map(func(entry: Variant) -> Variant: return whole(entry))
	if value is Dictionary:
		var copy := {}
		for key: Variant in value:
			copy[key] = whole(value[key])
		return copy
	return value
