class_name FunnelService
extends RefCounted
## 来た人がどの段階まで進んだか(GameDesign.md 22章 / Architecture.md 10.9節)。
##
## 段階ごとに「この端末で初めて通った」ときだけ `stats/funnel` の日ごとの人数へ1を足す。
## 端末の控えは送れたものだけを `sent` へ移すため、送れなかった段階は次の起動で送り直される。
## 失敗しても画面には何も出さない。

const STATS_PATH := "stats/funnel"
const STATS_RETRIES := 4
const DAY_PREFIX := "d"

const LAUNCH := "launch"
## 初めての起動の時刻(端末の現地時刻の時。`launch_at()` で2桁の時を付ける)。
const LAUNCH_AT_FORMAT := "launch_at_%02d"
const RETURN := "return"
const HOME := "home"
const TUTORIAL_START := "tutorial_start"
const TUTORIAL_CLEAR := "tutorial_clear"
const TUTORIAL_SKIP := "tutorial_skip"
const MATCH_END := "match_end"
const ONLINE_TRY := "online_try"
const ONLINE_END := "online_end"
const DAILY_PUZZLE := "daily_puzzle"
## ソロモードの遠征(GameDesign.md 27章)。
const SOLO_START := "solo_start"
const SOLO_WIN := "solo_win"
## 遠征の3段目から先の段(`solo_floor()` で段の番号を付ける)。
const SOLO_FLOOR_FORMAT := "solo_floor%d"
const SOLO_CLEAR := "solo_clear"
## 作戦ごとの踏破(`solo_clear_with()` で作戦のidを付ける)。
const SOLO_CLEAR_FORMAT := "solo_clear_%s"
const SOLO_AGAIN := "solo_again"
## 出発した深さ(`solo_start_depth()` で深さを付ける)。
const SOLO_START_DEPTH_FORMAT := "solo_start_depth%d"
## 2回目以降の出発で、前回と同じ作戦を選んだか変えたか(その端末の最初の1回)。
const SOLO_AGAIN_SAME := "solo_again_same"
const SOLO_AGAIN_CHANGED := "solo_again_changed"
## 中断した遠征を開き直した。
const SOLO_RESUME := "solo_resume"
## 最初の遠征の1段目(`reach_first_solo_battle()` で立てる)。
const SOLO_B1_START := "solo_b1_start"
const SOLO_B1_WIN := "solo_b1_win"
const SOLO_B1_LOSE := "solo_b1_lose"
const SOLO_B1_QUIT := "solo_b1_quit"
## 誘導対局の手順(`tutorial_step()` で番号を付ける)。
const TUTORIAL_STEP_FORMAT := "tutorial_%02d"
## 手順の中の通過(反転権のボタンを押した / 指示どおりに指して説明が出た)。手順の中のどこで抜けるかを見る。
const TUTORIAL_ARMED_FORMAT := "tutorial_%02d_armed"
const TUTORIAL_DONE_FORMAT := "tutorial_%02d_done"
## 誘導対局を飛ばした手順(`reach_tutorial_skip()` で番号を付ける)。
const TUTORIAL_SKIP_STEP_FORMAT := "tutorial_skip_%02d"
## ランクマッチの最初の待機(`RankedWaitFunnel`)。
const RANKED_WAIT := "ranked_wait"
const RANKED_WAIT_SECONDS: Array[int] = [5, 15, 30, 60]
const RANKED_WAIT_FORMAT := "ranked_wait_%d"
const RANKED_CPU := "ranked_cpu"
const RANKED_MATCHED := "ranked_matched"
const RANKED_CANCEL := "ranked_cancel"
## 人と当たるまでの秒数の帯(`ranked_matched_band()`)。`RANKED_WAIT_SECONDS` の秒数未満、最後より長ければ over。
const RANKED_MATCHED_WITHIN_FORMAT := "ranked_matched_in_%d"
const RANKED_MATCHED_OVER := "ranked_matched_over"
## ランクの月末報酬を受け取った。
const SEASON_REWARD := "season_reward"
## CPU戦を終えたときの思考レベル / 自分のデッキの主な弾(`reach_first_cpu_end()` が最初の1局だけ立てる)。
const MATCH_END_CPU_LEVEL_FORMAT := "match_end_cpu_lv%d"
const MATCH_END_CPU_LEVEL_PREFIX := "match_end_cpu_lv"
const MATCH_END_CPU_SET_FORMAT := "match_end_cpu_set_%s"

const KEY_FIRST_DAY := "first_day"
const KEY_SENT := "sent"
const KEY_PENDING := "pending"
const KEY_EXCLUDED := "excluded"
const KEY_LAST_THEME := "last_solo_theme"

const SAVE_PATH := "user://funnel.json"

## 書き出した版だけで数える(開発機での起動を実際の人数へ混ぜないため)。
static var _enabled := OS.has_feature("template")
static var _save_path := SAVE_PATH
static var _loaded := false
static var _state: Dictionary = {}
static var _sending := false


## 起動時に1度呼ぶ。初めての日を控え、別の日の起動なら「別の日に来た」も立てる。
static func on_launch() -> void:
	if not _enabled:
		return
	_ensure_loaded()
	var today := today_key()
	if str(_state.get(KEY_FIRST_DAY, "")).is_empty():
		# 数え始める前から遊んでいた端末は、初めて来た人ではないため一切数えない。
		if UiState.has_seen_home():
			_state[KEY_EXCLUDED] = true
		_state[KEY_FIRST_DAY] = today
		_save()
	if is_excluded():
		return
	if not has_reached(LAUNCH):
		_mark(launch_at(Time.get_time_dict_from_system()["hour"]), today)
	_mark(LAUNCH, today)
	if _state[KEY_FIRST_DAY] != today:
		_mark(RETURN, today)
	flush()


static func reach(step: String) -> void:
	if not _enabled:
		return
	_ensure_loaded()
	if is_excluded():
		return
	_mark(step, today_key())
	flush()


## 最初の遠征(`solo_again` を通る前)の1段目だけを数える(GameDesign.md 22章)。
static func reach_first_solo_battle(step: String, floor_index: int) -> void:
	if not _enabled or floor_index != 0 or has_reached(SOLO_AGAIN):
		return
	reach(step)


## 遠征の出発。初めてなら `solo_start`、2回目以降なら `solo_again` と、前回との作戦の同異を数える。
## 深さは出発のたびに数える(その端末で初めて出発した深さだけが立つ)。
static func reach_solo_departure(theme_id: String, depth: int) -> void:
	if not _enabled:
		return
	_ensure_loaded()
	if is_excluded():
		return
	var previous := str(_state.get(KEY_LAST_THEME, ""))
	_state[KEY_LAST_THEME] = theme_id
	_save()
	if has_reached(SOLO_START):
		var first_repeat := not has_reached(SOLO_AGAIN)
		reach(SOLO_AGAIN)
		if first_repeat and not previous.is_empty():
			reach(SOLO_AGAIN_SAME if previous == theme_id else SOLO_AGAIN_CHANGED)
	else:
		reach(SOLO_START)
	reach(solo_start_depth(depth))


## CPU戦の思考レベルと自分のデッキの主な弾は、その端末で最初に終えた1局だけを数える(GameDesign.md 22章)。
static func reach_first_cpu_end(level: int, deck: Array) -> void:
	if not _enabled or has_reached_prefix(MATCH_END_CPU_LEVEL_PREFIX):
		return
	reach(cpu_end_level(level))
	var set_id := main_set_of(deck)
	if not set_id.is_empty():
		reach(cpu_end_set(set_id))


## 飛ばした手順は端末で最初のスキップだけ数え、合計を `tutorial_skip` と揃える(GameDesign.md 22章)。
static func reach_tutorial_skip(index: int) -> void:
	if not _enabled:
		return
	_ensure_loaded()
	if is_excluded() or has_reached(TUTORIAL_SKIP):
		return
	var today := today_key()
	_mark(TUTORIAL_SKIP, today)
	_mark(tutorial_skip_at(index), today)
	flush()


## 控えてある段階を送る。サインインできなければ次の機会へ回す。
static func flush() -> void:
	if _sending or pending().is_empty() or NetSession.client == null:
		return
	_sending = true
	if await NetSession.sign_in():
		await flush_with(NetSession.client)
	_sending = false


## 送っている間に立った段階は、次の1本にまとめて送る(送信は直列にする)。
static func flush_with(client: FirestoreClient) -> void:
	while not pending().is_empty():
		var batch := pending().duplicate()
		if not await send(client, batch):
			return
		var sent: Array = _state.get(KEY_SENT, [])
		for step: String in batch:
			(_state[KEY_PENDING] as Dictionary).erase(step)
			sent.append(step)
		_state[KEY_SENT] = sent
		_save()


## `batch` は {段階: 日のキー}。集計の更新は `MatchRecordService._bump_stats()` と同じ流儀。
static func send(client: FirestoreClient, batch: Dictionary) -> bool:
	for _attempt in STATS_RETRIES:
		var meta: Dictionary = await client.get_document_meta(STATS_PATH)
		if not AccountService.read_succeeded(meta):
			return false
		var precondition: Dictionary = (
			{"updateTime": meta["update_time"]} if meta.get("exists", false) else {"exists": false}
		)
		var updated := merge(meta.get("fields", {}), batch, PortalInfo.site())
		if await client.commit([client.update_write(STATS_PATH, updated, precondition)]):
			return true
	return false


## 合計(`days`)と配信先ごと(`portals`)の両方へ同じ段階を足す。
static func merge(fields: Dictionary, batch: Dictionary, site: String) -> Dictionary:
	var days: Dictionary = (fields.get("days", {}) as Dictionary).duplicate(true)
	var portals: Dictionary = (fields.get("portals", {}) as Dictionary).duplicate(true)
	var site_days: Dictionary = portals.get(site, {})
	for step: String in batch:
		var day: String = batch[step]
		_bump(days, day, step)
		_bump(site_days, day, step)
	portals[site] = site_days
	return {"days": days, "portals": portals, "updated_at": Time.get_unix_time_from_system()}


static func _bump(days: Dictionary, day: String, step: String) -> void:
	var counts: Dictionary = days.get(day, {})
	counts[step] = int(counts.get(step, 0)) + 1
	days[day] = counts


static func tutorial_step(index: int) -> String:
	return TUTORIAL_STEP_FORMAT % index


static func tutorial_armed(index: int) -> String:
	return TUTORIAL_ARMED_FORMAT % index


static func tutorial_done(index: int) -> String:
	return TUTORIAL_DONE_FORMAT % index


static func tutorial_skip_at(index: int) -> String:
	return TUTORIAL_SKIP_STEP_FORMAT % index


static func solo_floor(number: int) -> String:
	return SOLO_FLOOR_FORMAT % number


static func launch_at(hour: int) -> String:
	return LAUNCH_AT_FORMAT % hour


static func solo_clear_with(theme_id: String) -> String:
	return SOLO_CLEAR_FORMAT % theme_id


static func ranked_wait_after(seconds: int) -> String:
	return RANKED_WAIT_FORMAT % seconds


static func solo_start_depth(depth: int) -> String:
	return SOLO_START_DEPTH_FORMAT % depth


static func cpu_end_level(level: int) -> String:
	return MATCH_END_CPU_LEVEL_FORMAT % level


static func cpu_end_set(set_id: String) -> String:
	return MATCH_END_CPU_SET_FORMAT % set_id


## 人と当たるまでに待った秒数の帯のキー。
static func ranked_matched_band(seconds: float) -> String:
	for limit: int in RANKED_WAIT_SECONDS:
		if seconds < limit:
			return RANKED_MATCHED_WITHIN_FORMAT % limit
	return RANKED_MATCHED_OVER


## デッキ(`Array[CardData]`)で最も枚数の多い弾。同数なら id の小さいほう。弾を持たないカードだけなら空。
static func main_set_of(deck: Array) -> String:
	var counts: Dictionary = {}
	for card: CardData in deck:
		if card != null and not card.set_id.is_empty():
			counts[card.set_id] = int(counts.get(card.set_id, 0)) + 1
	var best := ""
	for set_id: String in counts:
		if (
			best.is_empty()
			or counts[set_id] > counts[best]
			or (counts[set_id] == counts[best] and set_id < best)
		):
			best = set_id
	return best


## Firestoreのフィールドパスで数字始まりを避けるため、先頭に英字を付ける。
static func today_key() -> String:
	var date := Time.get_date_dict_from_system()
	return "%s%04d%02d%02d" % [DAY_PREFIX, date["year"], date["month"], date["day"]]


static func pending() -> Dictionary:
	_ensure_loaded()
	return _state.get(KEY_PENDING, {})


static func is_excluded() -> bool:
	_ensure_loaded()
	return bool(_state.get(KEY_EXCLUDED, false))


static func has_reached(step: String) -> bool:
	_ensure_loaded()
	return (_state.get(KEY_SENT, []) as Array).has(step) or pending().has(step)


static func has_reached_prefix(prefix: String) -> bool:
	_ensure_loaded()
	for step: String in _state.get(KEY_SENT, []):
		if step.begins_with(prefix):
			return true
	for step: String in pending():
		if step.begins_with(prefix):
			return true
	return false


## テストが実データを触らずに動かすための差し替え。`path` を空にすると元へ戻す。
static func use_for_test(path: String) -> void:
	_enabled = not path.is_empty() or OS.has_feature("template")
	_save_path = SAVE_PATH if path.is_empty() else path
	reload_state()


static func reload_state() -> void:
	_loaded = false
	_state = {}
	_ensure_loaded()


static func _mark(step: String, day: String) -> void:
	if has_reached(step):
		return
	var queued: Dictionary = pending()
	queued[step] = day
	_state[KEY_PENDING] = queued
	_save()


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(_save_path, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_state = parsed


static func _save() -> void:
	var file := FileAccess.open(_save_path, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_state))
	file.close()
