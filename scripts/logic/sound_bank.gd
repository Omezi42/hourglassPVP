class_name SoundBank
extends RefCounted

## 効果音の再生と、効果音・BGM双方の音量設定を1箇所に集約する薄いクラス。
## MatchSetup/DeckSave/NetSessionと同じ「Autoloadを使わずstaticで持つ」流儀に揃える。
## ensure_ready()は起動時にMainから1度だけ呼び、AudioStreamPlayerのプールを
## 常駐ノードとして生成する(staticクラス自体はNodeではないため、再生には実ノードが要る)。
## BGMの再生自体はMusicPlayerが担当し、こちらは音量の単一情報源としてのみ関わる
## (設定の読み書きを2クラスへ分散させると、同じJSONファイルを互いに上書きし合うため)。

## 音源はすべて `tools/build_sfx.py` が書き出す(CC0の録音+合成。GameDesign.md 9章)。
## **出来事ごとに専用の音を持ち、音量は音源の側で揃えてある**ため、再生時に高さや
## 音量比をいじらない。ユーザーの音量はバス(SFX / BGM)の音量で効かせる。
## 並びは保存データではないが、テストの `play_log` と突き合わせるため末尾へ足す。
enum Sfx {
	FLIP,
	PLACE,
	CLASH,
	DAMAGE,
	RESULT_WIN,
	RESULT_LOSE,
	BUTTON,
	UNIT_BREAK,
	GLASS_BREAK,
	HOVER,
	TURN_END,
	TURN_START,
	POISON_MELT,
	VESSEL_SHATTER,
	SIG_CHRONOS,
	SIG_CLOCKTOWER,
	MATCH_START,
	TURN_ORDER,
	SIG_FREEZE,
	SIG_RELIC,
	SIG_MIDDLE,
	SIG_PHASE,
	SIG_GRAIN,
	SIG_DASH,
	SIG_SHIELD,
	SIG_SAND,
	SIG_WATCHER,
	SIG_GLASS,
	SIG_VAMP,
	SIG_DRILL,
	SIG_LANCE,
	SIG_TWIN,
	SIG_LOCK,
	SIG_GATE,
	SIG_POISON,
	SIG_GUARD,
	SIG_MIRROR,
	SIG_WALL,
	SIG_BYPASS,
	SIG_COLOSSUS,
	SIG_OBELISK,
	SIG_TOWER,
	SIG_ANCHOR,
	SIG_SAGE,
	SIG_GRIMOIRE,
	SIG_MAESTRO,
	SIG_ZERO_HOUR,
	SIG_NECROPOLIS,
	SIG_HOLD,
	SIG_BASTION,
	SIG_CHASER,
	SIG_CARILLON,
	SIG_CLOCKWORK,
	SIG_METEOR,
	SIG_SIBYL,
	SIG_SLUICE,
	SIG_LEECH,
	SIG_MAELSTROM,
	SIG_PIPER,
	SIG_TOLL,
	SIG_FENCER,
	SIG_SCOUT,
	SIG_MIRAGE,
	SIG_JANUS,
	DEAL,
	RISE_LIGHT,
	RISE_MID,
	RISE_HEAVY,
	PLACE_LIGHT,
	PLACE_HEAVY,
	RUN,
	RUN_QUICK,
	SETTLE,
	DAMAGE_HEAVY,
	THROW,
	HURT_SMALL,
	HURT_MID,
	HURT_LARGE,
	RECALL,
	CARD_REVEAL,
	CARD_MELT,
	SPELL_LIGHT,
	SPELL,
	BOARD_OPEN,
	SHIFT,
	GOLD,
	MANA_1,
	MANA_2,
	MANA_3,
	MANA_4,
	MANA_5,
	MANA_6,
	MANA_7,
	PACK_OPEN,
	LEGEND_RISE,
	LEGEND,
	## 器の鳴り。素材と上の砂の割合ごとにファイルが分かれるため、`play_vessel()` で鳴らす。
	VESSEL,
	STAR,
	RANK_FILL,
	RANK_UP,
	BUTTON_SOFT,
	DIG_BRUSH,
	STAND,
	FACE_OFF,
	RANK_STEP,
	PACK_PICK,
	GOODS,
	PACK_FALL,
	PILE_SWELL,
	CARD_DIG,
	CARD_STAND,
	CARD_SPARK,
	CARD_DUST,
	TIME_STOP,
	FOE_SEATED,
}

const SETTINGS_PATH := "user://sound_settings.json"
const SFX_BUS := &"SFX"
const BGM_BUS := &"BGM"
## 被弾・破壊・決着が重なっても鳴っている音を途中で切らないための同時再生数。
const PLAYER_POOL_SIZE := 12
## ホバー音をなぞって連続で鳴らさないための間隔。手札を横切ると数十msおきに乗り換えるため。
const HOVER_MIN_INTERVAL_MS := 70
const MIN_AUDIBLE_VOLUME := 0.0001
const SILENT_DB := -80.0
const DEFAULT_SFX_VOLUME := 0.8
const DEFAULT_BGM_VOLUME := 0.7

const SFX_PATHS := {
	Sfx.FLIP: "res://assets/sfx/flip.wav",
	Sfx.PLACE: "res://assets/sfx/place_mid.wav",
	Sfx.CLASH: "res://assets/sfx/clash.wav",
	Sfx.DAMAGE: "res://assets/sfx/damage.wav",
	Sfx.RESULT_WIN: "res://assets/sfx/result_win.wav",
	Sfx.RESULT_LOSE: "res://assets/sfx/result_lose.wav",
	Sfx.BUTTON: "res://assets/sfx/press.wav",
	Sfx.UNIT_BREAK: "res://assets/sfx/unit_break.wav",
	Sfx.GLASS_BREAK: "res://assets/sfx/glass_break.wav",
	Sfx.HOVER: "res://assets/sfx/hover.wav",
	Sfx.TURN_END: "res://assets/sfx/turn_end.wav",
	Sfx.TURN_START: "res://assets/sfx/turn_start.wav",
	Sfx.POISON_MELT: "res://assets/sfx/poison_melt.wav",
	Sfx.VESSEL_SHATTER: "res://assets/sfx/vessel_shatter.wav",
	Sfx.SIG_CHRONOS: "res://assets/sfx/sig_chronos.wav",
	Sfx.SIG_CLOCKTOWER: "res://assets/sfx/sig_clocktower.wav",
	Sfx.MATCH_START: "res://assets/sfx/match_start.wav",
	Sfx.TURN_ORDER: "res://assets/sfx/turn_order.wav",
	Sfx.SIG_FREEZE: "res://assets/sfx/sig_freeze.wav",
	Sfx.SIG_RELIC: "res://assets/sfx/sig_relic.wav",
	Sfx.SIG_MIDDLE: "res://assets/sfx/sig_middle.wav",
	Sfx.SIG_PHASE: "res://assets/sfx/sig_phase.wav",
	Sfx.SIG_GRAIN: "res://assets/sfx/sig_grain.wav",
	Sfx.SIG_DASH: "res://assets/sfx/sig_dash.wav",
	Sfx.SIG_SHIELD: "res://assets/sfx/sig_shield.wav",
	Sfx.SIG_SAND: "res://assets/sfx/sig_sand.wav",
	Sfx.SIG_WATCHER: "res://assets/sfx/sig_watcher.wav",
	Sfx.SIG_GLASS: "res://assets/sfx/sig_glass.wav",
	Sfx.SIG_VAMP: "res://assets/sfx/sig_vamp.wav",
	Sfx.SIG_DRILL: "res://assets/sfx/sig_drill.wav",
	Sfx.SIG_LANCE: "res://assets/sfx/sig_lance.wav",
	Sfx.SIG_TWIN: "res://assets/sfx/sig_twin.wav",
	Sfx.SIG_LOCK: "res://assets/sfx/sig_lock.wav",
	Sfx.SIG_GATE: "res://assets/sfx/sig_gate.wav",
	Sfx.SIG_POISON: "res://assets/sfx/sig_poison.wav",
	Sfx.SIG_GUARD: "res://assets/sfx/sig_guard.wav",
	Sfx.SIG_MIRROR: "res://assets/sfx/sig_mirror.wav",
	Sfx.SIG_WALL: "res://assets/sfx/sig_wall.wav",
	Sfx.SIG_BYPASS: "res://assets/sfx/sig_bypass.wav",
	Sfx.SIG_COLOSSUS: "res://assets/sfx/sig_colossus.wav",
	Sfx.SIG_OBELISK: "res://assets/sfx/sig_obelisk.wav",
	Sfx.SIG_TOWER: "res://assets/sfx/sig_tower.wav",
	Sfx.SIG_ANCHOR: "res://assets/sfx/sig_anchor.wav",
	Sfx.SIG_SAGE: "res://assets/sfx/sig_sage.wav",
	Sfx.SIG_GRIMOIRE: "res://assets/sfx/sig_grimoire.wav",
	Sfx.SIG_MAESTRO: "res://assets/sfx/sig_maestro.wav",
	Sfx.SIG_ZERO_HOUR: "res://assets/sfx/sig_zero_hour.wav",
	Sfx.SIG_NECROPOLIS: "res://assets/sfx/sig_necropolis.wav",
	Sfx.SIG_HOLD: "res://assets/sfx/sig_hold.wav",
	Sfx.SIG_BASTION: "res://assets/sfx/sig_bastion.wav",
	Sfx.SIG_CHASER: "res://assets/sfx/sig_chaser.wav",
	Sfx.SIG_CARILLON: "res://assets/sfx/sig_carillon.wav",
	Sfx.SIG_CLOCKWORK: "res://assets/sfx/sig_clockwork.wav",
	Sfx.SIG_METEOR: "res://assets/sfx/sig_meteor.wav",
	Sfx.SIG_SIBYL: "res://assets/sfx/sig_sibyl.wav",
	Sfx.SIG_SLUICE: "res://assets/sfx/sig_sluice.wav",
	Sfx.SIG_LEECH: "res://assets/sfx/sig_leech.wav",
	Sfx.SIG_MAELSTROM: "res://assets/sfx/sig_maelstrom.wav",
	Sfx.SIG_PIPER: "res://assets/sfx/sig_piper.wav",
	Sfx.SIG_TOLL: "res://assets/sfx/sig_toll.wav",
	Sfx.SIG_FENCER: "res://assets/sfx/sig_fencer.wav",
	Sfx.SIG_SCOUT: "res://assets/sfx/sig_scout.wav",
	Sfx.SIG_MIRAGE: "res://assets/sfx/sig_mirage.wav",
	Sfx.SIG_JANUS: "res://assets/sfx/sig_janus.wav",
	Sfx.DEAL: "res://assets/sfx/deal.wav",
	Sfx.RISE_LIGHT: "res://assets/sfx/rise_light.wav",
	Sfx.RISE_MID: "res://assets/sfx/rise_mid.wav",
	Sfx.RISE_HEAVY: "res://assets/sfx/rise_heavy.wav",
	Sfx.PLACE_LIGHT: "res://assets/sfx/place_light.wav",
	Sfx.PLACE_HEAVY: "res://assets/sfx/place_heavy.wav",
	Sfx.RUN: "res://assets/sfx/run.wav",
	Sfx.RUN_QUICK: "res://assets/sfx/run_quick.wav",
	Sfx.SETTLE: "res://assets/sfx/settle.wav",
	Sfx.DAMAGE_HEAVY: "res://assets/sfx/damage_heavy.wav",
	Sfx.THROW: "res://assets/sfx/throw.wav",
	Sfx.HURT_SMALL: "res://assets/sfx/hurt_small.wav",
	Sfx.HURT_MID: "res://assets/sfx/hurt_mid.wav",
	Sfx.HURT_LARGE: "res://assets/sfx/hurt_large.wav",
	Sfx.RECALL: "res://assets/sfx/recall.wav",
	Sfx.CARD_REVEAL: "res://assets/sfx/card_reveal.wav",
	Sfx.CARD_MELT: "res://assets/sfx/card_melt.wav",
	Sfx.SPELL_LIGHT: "res://assets/sfx/spell_light.wav",
	Sfx.SPELL: "res://assets/sfx/spell.wav",
	Sfx.BOARD_OPEN: "res://assets/sfx/board_open.wav",
	Sfx.SHIFT: "res://assets/sfx/shift.wav",
	Sfx.GOLD: "res://assets/sfx/gold.wav",
	Sfx.MANA_1: "res://assets/sfx/mana_1.wav",
	Sfx.MANA_2: "res://assets/sfx/mana_2.wav",
	Sfx.MANA_3: "res://assets/sfx/mana_3.wav",
	Sfx.MANA_4: "res://assets/sfx/mana_4.wav",
	Sfx.MANA_5: "res://assets/sfx/mana_5.wav",
	Sfx.MANA_6: "res://assets/sfx/mana_6.wav",
	Sfx.MANA_7: "res://assets/sfx/mana_7.wav",
	Sfx.PACK_OPEN: "res://assets/sfx/pack_open.wav",
	Sfx.STAR: "res://assets/sfx/star.wav",
	Sfx.RANK_FILL: "res://assets/sfx/rank_fill.wav",
	Sfx.RANK_UP: "res://assets/sfx/rank_up.wav",
	Sfx.LEGEND_RISE: "res://assets/sfx/legend_rise.wav",
	Sfx.LEGEND: "res://assets/sfx/legend.wav",
	Sfx.BUTTON_SOFT: "res://assets/sfx/press_soft.wav",
	Sfx.DIG_BRUSH: "res://assets/sfx/dig_brush.wav",
	Sfx.STAND: "res://assets/sfx/stand.wav",
	Sfx.FACE_OFF: "res://assets/sfx/face_off.wav",
	Sfx.RANK_STEP: "res://assets/sfx/rank_step.wav",
	Sfx.PACK_PICK: "res://assets/sfx/pack_pick.wav",
	Sfx.GOODS: "res://assets/sfx/goods.wav",
	Sfx.PACK_FALL: "res://assets/sfx/pack_fall.wav",
	Sfx.PILE_SWELL: "res://assets/sfx/pile_swell.wav",
	Sfx.CARD_DIG: "res://assets/sfx/card_dig.wav",
	Sfx.CARD_STAND: "res://assets/sfx/card_stand.wav",
	Sfx.CARD_SPARK: "res://assets/sfx/card_spark.wav",
	Sfx.CARD_DUST: "res://assets/sfx/card_dust.wav",
	Sfx.TIME_STOP: "res://assets/sfx/time_stop.wav",
	Sfx.FOE_SEATED: "res://assets/sfx/foe_seated.wav",
	Sfx.VESSEL: "res://assets/sfx/vessel_glass_1.wav",
}
## 奥の丘(相手側)で鳴る版を持つ音。ファイル名の末尾に `FAR_SUFFIX` が付く。
const FAR_SOUNDS: Array[Sfx] = [
	Sfx.FLIP,
	Sfx.UNIT_BREAK,
	Sfx.RISE_LIGHT,
	Sfx.RISE_MID,
	Sfx.RISE_HEAVY,
	Sfx.PLACE_LIGHT,
	Sfx.PLACE,
	Sfx.PLACE_HEAVY,
]
const FAR_SUFFIX := "_far"
## 器が鳴る素材(`HourglassFormData.rings_as`)と、上の砂の割合の段の境目(`tools/sfx_parts.py` の `VESSEL_LEVELS`)。
const VESSELS: Array[String] = ["iron", "brass", "glass", "stone", "wood", "cloth"]
const VESSEL_STEPS: Array[float] = [0.3, 0.65]
const VESSEL_PATH := "res://assets/sfx/vessel_%s_%d.wav"

static var _players: Array[AudioStreamPlayer] = []
static var _streams: Dictionary = {}
static var _next_player_index := 0
## ホバー音は専用の1本で鳴らす。プールを使うと、鳴っている被弾や決着の音を
## ホバーが途中で奪ってしまう。
static var _hover_player: AudioStreamPlayer = null
static var _last_hover_ms := -HOVER_MIN_INTERVAL_MS
## 音のファイルごとの、最後に鳴らしたフレーム。
static var _last_frame: Dictionary = {}
## static varの初期化式はクラスへの初回アクセス時に一度だけ評価されるため、
## ensure_ready()(AudioStreamPlayerを配置できるNodeが要る)を待たずに、
## 音量設定を早期に確定できる。ホーム画面の設定ボタンはMainより先に
## _ready()が走るため、ここで読み込んでおかないと初期表示が反映されない。
static var _sfx_volume := _load_volume("sfx_volume", DEFAULT_SFX_VOLUME)
static var _bgm_volume := _load_volume("bgm_volume", DEFAULT_BGM_VOLUME)
## 実際に音を鳴らせない(ensure_ready未実行/ヘッドレス等)環境でも呼び出し履歴を追えるよう、
## 再生要求(音量0時は除く)を記録する。UIの見た目確認に加え、自動テストでの検証にも使う。
static var play_log: Array[Sfx] = []


static func ensure_ready(parent: Node) -> void:
	if _players.size() > 0:
		return
	_apply_bus_volume(SFX_BUS, _sfx_volume)
	_apply_bus_volume(BGM_BUS, _bgm_volume)
	# 音が重なったときに割れないよう、全体の出口で頭を押さえる。
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in range(PLAYER_POOL_SIZE):
		_players.append(_make_player(parent))
	_hover_player = _make_player(parent)


## `far` は奥の丘で起きた音。奥の版を持たない音は、同じ音のまま鳴る。
static func play(sfx: Sfx, far := false) -> void:
	if _sfx_volume <= 0.0:
		return
	if sfx == Sfx.HOVER:
		var now := Time.get_ticks_msec()
		if now - _last_hover_ms < HOVER_MIN_INTERVAL_MS:
			return
		_last_hover_ms = now
	_play_file(sfx, _path_of(SFX_PATHS[sfx], far and FAR_SOUNDS.has(sfx)))


## 器の鳴り(GameDesign.md 9章)。`share` は上の砂(体力)の割合で、少ないほど高く細い。
static func play_vessel(kind: String, share: float, far := false) -> void:
	if _sfx_volume <= 0.0:
		return
	var step := 0
	for edge in VESSEL_STEPS:
		if share >= edge:
			step += 1
	_play_file(Sfx.VESSEL, _path_of(VESSEL_PATH % [kind, step], far))


## 形 `art_key` の器が、上の砂の割合 `share` で鳴る。対局の駒でない器(封をした砂時計など)が使う。
static func play_form(art_key: String, share: float) -> void:
	play_vessel(HourglassForms.form(art_key).rings_as, share)


static func _path_of(path: String, far: bool) -> String:
	return "%s%s.%s" % [path.get_basename(), FAR_SUFFIX, path.get_extension()] if far else path


## 同じ音は同じフレームに1度だけ鳴らす。全体への効果で駒の数だけ重なると、音量だけが跳ね上がるため。
static func _play_file(sfx: Sfx, path: String) -> void:
	var frame := Engine.get_process_frames()
	if _last_frame.get(path, -1) == frame:
		return
	_last_frame[path] = frame
	play_log.append(sfx)
	if _players.is_empty():
		return
	var stream := _stream(path)
	if stream == null:
		return
	var player := _hover_player if sfx == Sfx.HOVER else _free_player()
	player.stream = stream
	player.play()


## 効果音の音源は読み込んだものを持ち続ける。Web版は音源ごとに音のデータをブラウザ側へ登録し、
## 音源が解放されても登録を消さない。手放すと次の `load()` が別の音源を作って登録が積み上がる(Pitfalls.md)。
static func _stream(path: String) -> AudioStream:
	if not _streams.has(path):
		_streams[path] = load(path)
	return _streams[path]


static func get_sfx_volume() -> float:
	return _sfx_volume


static func set_sfx_volume(value: float) -> void:
	_sfx_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(SFX_BUS, _sfx_volume)
	_save_settings()


## 0.0(無音)〜1.0(最大)のBGM音量。
static func get_bgm_volume() -> float:
	return _bgm_volume


static func set_bgm_volume(value: float) -> void:
	_bgm_volume = clampf(value, 0.0, 1.0)
	_apply_bus_volume(BGM_BUS, _bgm_volume)
	_save_settings()


static func is_muted() -> bool:
	return _sfx_volume <= 0.0


## シーンツリーを走査し、全Buttonのpressedへボタン押下音、mouse_enteredへホバー音を
## 接続する(GameDesign.md 9章)。個別に繋ぐと数が多く漏れやすいため、
## Main起動時に一括で呼ぶ想定。
static func wire_buttons(root: Node) -> void:
	_wire_button(root)
	for child in root.get_children():
		wire_buttons(child)


## 起動時のボタンに加え、後からツリーへ足したボタンにも音をつなぐ。表示のたびに作り直す
## ボタンが無音のまま残らないようにするため。
static func wire_tree(root: Node) -> void:
	wire_buttons(root)
	var tree := root.get_tree()
	if not tree.node_added.is_connected(_wire_button):
		tree.node_added.connect(_wire_button)


static func _wire_button(node: Node) -> void:
	if not node is Button:
		return
	var button := node as Button
	var press_callback := play.bind(Sfx.BUTTON)
	if not button.pressed.is_connected(press_callback):
		button.pressed.connect(press_callback)
	var hover_callback := _on_button_hovered.bind(button)
	if not button.mouse_entered.is_connected(hover_callback):
		button.mouse_entered.connect(hover_callback)


## 押せない(無効の)ボタンでは鳴らさない。ホバーの見た目も変わらないのに音だけ返ると、
## 押せるように聞こえる。
static func _on_button_hovered(button: Button) -> void:
	if not button.disabled:
		play(Sfx.HOVER)


static func _make_player(parent: Node) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.bus = SFX_BUS
	parent.add_child(player)
	return player


## 鳴り終わっている1本を選ぶ。すべて鳴っていれば、順番が最も古いものを譲ってもらう。
static func _free_player() -> AudioStreamPlayer:
	for i in range(_players.size()):
		var index := (_next_player_index + i) % _players.size()
		if not _players[index].playing:
			_next_player_index = (index + 1) % _players.size()
			return _players[index]
	var oldest := _players[_next_player_index]
	_next_player_index = (_next_player_index + 1) % _players.size()
	return oldest


## バスが無ければ作る。バスの構成をファイル(default_bus_layout.tres)で持たないのは、
## 2本しかないうえ、音量の単一情報源であるこのクラスの近くに置きたいため。
static func bus_index(bus: StringName) -> int:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		return index
	# add_bus()はWeb版(サンプル再生)でブラウザ側のバスの並びがずれ、出口の無い輪になって
	# 全く鳴らなくなる(Pitfalls.md)。bus_countを増やす経路は末尾へ正しく足される。
	index = AudioServer.bus_count
	AudioServer.bus_count = index + 1
	AudioServer.set_bus_name(index, bus)
	AudioServer.set_bus_send(index, &"Master")
	return index


static func _apply_bus_volume(bus: StringName, value: float) -> void:
	var index := bus_index(bus)
	AudioServer.set_bus_volume_db(index, volume_to_db(value))
	AudioServer.set_bus_mute(index, value <= MIN_AUDIBLE_VOLUME)


## スライダーの値を音量へ。**振幅の2乗で効かせる**と、耳の感じ方(対数)に近くなり、
## 半分へ下げたときに「半分くらいになった」と聞こえる。線形のままだと上半分がほぼ変わらない。
static func volume_to_db(value: float) -> float:
	if value <= MIN_AUDIBLE_VOLUME:
		return SILENT_DB
	return linear_to_db(value * value)


## 効果音・BGMを分ける前の保存データは音量を単一キー"volume"で持っていた。
## 見つかった場合は両系統の初期値として読み、次回保存時に新形式へ移行する。
static func _load_volume(key: String, fallback: float) -> float:
	var data := _read_settings()
	if data.has(key):
		return clampf(float(data[key]), 0.0, 1.0)
	if data.has("volume"):
		return clampf(float(data["volume"]), 0.0, 1.0)
	return fallback


static func _read_settings() -> Dictionary:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return {}
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	return parsed


static func _save_settings() -> void:
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({"sfx_volume": _sfx_volume, "bgm_volume": _bgm_volume}))
