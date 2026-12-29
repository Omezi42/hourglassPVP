class_name SoloProgress
extends RefCounted
## ソロモードの進み具合(GameDesign.md 27章、Architecture.md 10.15節)。越えた関門と強さ・倒した主・
## 受け取った節目・今週の主の自己最高を、`user://solo_progress.json` へアカウントごと(未サインインは `"local"`)に持つ。
##
## アカウントへ同期する(Architecture.md 10.23節)。以前の版の項は読まず、消さずに残す。

const SAVE_PATH := "user://solo_progress.json"
const GATES := "gates"
const TRIED := "tried"
const LAST_GATE := "last_gate"
const MILESTONES := "milestones"
const WEEKLY := "weekly_boss"
## 主を倒したことを `gates` に残す値(主に強さの段は無い)。
const BEATEN := 1

static var _loaded := false
static var _muted := false
static var _data: Dictionary = {}


## 越えた強さ(`SoloChallenge.Level`)。主は倒していれば1。
static func level_of(uid: String, gate_id: String) -> int:
	return int((_entry(uid)[GATES] as Dictionary).get(gate_id, 0))


## 越えた関門の数(強さは問わない)。
static func crossed_count(uid: String) -> int:
	return _count(uid, SoloGateLibrary.all_gates())


static func beaten_count(uid: String) -> int:
	return _count(uid, SoloGateLibrary.all_bosses())


## 主が現れていて挑めるか。関門はいつでも挑める。
static func is_open(uid: String, gate: SoloGateData) -> bool:
	return crossed_count(uid) >= gate.opens_at


## 次に現れる主。全部現れていれば null。
static func next_boss(uid: String) -> SoloGateData:
	for boss in SoloGateLibrary.all_bosses():
		if not is_open(uid, boss):
			return boss
	return null


## まだ受け取っていない限定カードのうち、次に届くもの。無ければ空。`need` は `SoloRewards.GATES` か `BOSSES`。
static func next_card(uid: String, need: String) -> Dictionary:
	var received: Array = _entry(uid)[MILESTONES]
	for one in SoloRewards.MILESTONES:
		if one.has(need) and not received.has(one["id"]):
			return one
	return {}


## 関門・主・今週の主のどれかに挑んだことがあるか(GameDesign.md 18章「つぎはここ」)。
static func has_tried(uid: String) -> bool:
	return bool(_entry(uid).get(TRIED, false))


static func mark_tried(uid: String) -> void:
	if has_tried(uid):
		return
	var entry := _entry(uid)
	entry[TRIED] = true
	_commit(uid, entry)


## 関門の画面で最後に選んでいたid。初めてなら空。
static func last_gate(uid: String) -> String:
	return str(_entry(uid).get(LAST_GATE, ""))


## 選び直しは手元にだけ控え、次に送る機会へ任せる(選ぶたびに通信しない)。
static func remember_gate(uid: String, gate_id: String) -> void:
	_entry(uid)[LAST_GATE] = gate_id
	_save()


## その週の自己最高 `{"turns", "hp"}`。まだ倒していなければ空。
static func weekly_best(uid: String, week: String) -> Dictionary:
	var slot: Variant = _entry(uid).get(WEEKLY, null)
	if not (slot is Dictionary) or str((slot as Dictionary).get("week", "")) != week:
		return {}
	return slot


## 勝ちを残し、新しく届いたものを返す。`turns` は自分の手番の数、`hp` は残りHP。
static func record_win(
	uid: String, challenge: SoloChallenge, turns: int, hp: int
) -> SoloRewards.Earned:
	var entry := _entry(uid)
	var earned := SoloRewards.Earned.new()
	if challenge.is_weekly():
		_record_week(uid, entry, challenge, turns, hp, earned)
	else:
		_record_gate(entry, challenge, earned)
	var beaten := beaten_count(uid)
	if entry.get(WEEKLY, null) is Dictionary:
		beaten = maxi(beaten, 1)
	var already: Array = entry[MILESTONES]
	earned.milestones = SoloRewards.reached(crossed_count(uid), beaten, already)
	for one in earned.milestones:
		already.append(one["id"])
	_commit(uid, entry)
	return earned


static func _record_gate(
	entry: Dictionary, challenge: SoloChallenge, earned: SoloRewards.Earned
) -> void:
	var gates: Dictionary = entry[GATES]
	var gate := challenge.gate
	var before := int(gates.get(gate.id, 0))
	if gate.is_boss():
		earned.gold = SoloRewards.BOSS_GOLD if before < BEATEN else 0
		gates[gate.id] = BEATEN
		return
	earned.gold = SoloRewards.gate_gold(before, challenge.level)
	gates[gate.id] = maxi(before, challenge.level)


static func _record_week(
	uid: String,
	entry: Dictionary,
	challenge: SoloChallenge,
	turns: int,
	hp: int,
	earned: SoloRewards.Earned
) -> void:
	var best := weekly_best(uid, challenge.week)
	var boss := challenge.gate
	earned.gold = SoloRewards.WEEKLY_GOLD if best.is_empty() else 0
	earned.is_best = (
		best.is_empty()
		or (
			WeeklyBoss.score_of(boss, turns, hp)
			> WeeklyBoss.score_of(boss, int(best["turns"]), int(best["hp"]))
		)
	)
	if earned.is_best:
		entry[WEEKLY] = {"week": challenge.week, "turns": turns, "hp": hp}


## アカウントへ送る値。
static func sync_snapshot(uid: String) -> Dictionary:
	return _entry(uid).duplicate(true)


## アカウントにある記録を手元へ合わせる(GameDesign.md 14章「食い違ったときの決め方」)。
## **手元のほうが進んでいれば true**(送り直しが要る)。
static func merge_remote(uid: String, remote: Dictionary) -> bool:
	var entry := _entry(uid)
	var ahead := false
	var gates: Dictionary = entry[GATES]
	var remote_gates: Dictionary = _dict_of(remote, GATES)
	for id: String in remote_gates:
		gates[id] = maxi(int(gates.get(id, 0)), int(remote_gates[id]))
	for id: String in gates:
		ahead = ahead or int(gates[id]) > int(remote_gates.get(id, 0))
	var milestones: Array = entry[MILESTONES]
	var remote_milestones: Variant = remote.get(MILESTONES, [])
	for id: Variant in remote_milestones if remote_milestones is Array else []:
		if not milestones.has(str(id)):
			milestones.append(str(id))
	ahead = ahead or milestones.size() > (remote_milestones as Array).size()
	ahead = ahead or (has_tried(uid) and not bool(remote.get(TRIED, false)))
	entry[TRIED] = has_tried(uid) or bool(remote.get(TRIED, false))
	ahead = _merge_week(entry, _dict_of(remote, WEEKLY)) or ahead
	for key: String in remote:
		if not entry.has(key):
			entry[key] = remote[key]
	_save()
	return ahead


## 新しい週を、同じ週なら良いほうを残す。手元のほうが良ければ true。
static func _merge_week(entry: Dictionary, remote: Dictionary) -> bool:
	var own := _dict_of(entry, WEEKLY)
	if remote.is_empty():
		return not own.is_empty()
	if own.is_empty() or _is_better_week(remote, own):
		entry[WEEKLY] = remote.duplicate()
		return false
	return _is_better_week(own, remote)


static func _is_better_week(one: Dictionary, other: Dictionary) -> bool:
	var week := str(one.get("week", ""))
	if week != str(other.get("week", "")):
		return week > str(other.get("week", ""))
	var boss := WeeklyBoss.boss_of(week)
	return (
		WeeklyBoss.score_of(boss, int(one["turns"]), int(one["hp"]))
		> WeeklyBoss.score_of(boss, int(other["turns"]), int(other["hp"]))
	)


static func _dict_of(from: Dictionary, key: String) -> Dictionary:
	var found: Variant = from.get(key, null)
	return found if found is Dictionary else {}


static func reset_for_test() -> void:
	_muted = true
	_loaded = true
	_data = {}


static func _count(uid: String, gates: Array[SoloGateData]) -> int:
	return gates.filter(func(gate: SoloGateData) -> bool: return level_of(uid, gate.id) > 0).size()


static func _entry(uid: String) -> Dictionary:
	_ensure_loaded()
	var key := _key(uid)
	if not (_data.get(key, null) is Dictionary):
		_data[key] = {}
	var entry: Dictionary = _data[key]
	if not (entry.get(GATES, null) is Dictionary):
		entry[GATES] = {}
	if not (entry.get(MILESTONES, null) is Array):
		entry[MILESTONES] = []
	return entry


## 記録を変えたときの書き込み。控えてからアカウントへ送る。
static func _commit(uid: String, entry: Dictionary) -> void:
	_data[_key(uid)] = entry
	_save()
	AccountSyncService.push_solo(uid)


static func _key(uid: String) -> String:
	return uid if not uid.is_empty() else "local"


static func _ensure_loaded() -> void:
	if _loaded:
		return
	_loaded = true
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		_data = parsed


static func _save() -> void:
	if _muted:
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify(_data))
	file.close()
