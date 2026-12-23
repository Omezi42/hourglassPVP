class_name SoloGateLibrary
extends RefCounted
## data/solo_gates/ の関門と data/solo_bosses/ の主(GameDesign.md 27章)を、画面に並ぶ順に返す。
## 主は関門と同じ`SoloGateData`で持つ。`PuzzleLibrary` と同じ「Autoloadを使わずstaticで持つ」流儀。

const GATES_DIR := "res://data/solo_gates"
const BOSSES_DIR := "res://data/solo_bosses"

static var _cache: Array[SoloGateData] = []
static var _boss_cache: Array[SoloGateData] = []


static func all_gates() -> Array[SoloGateData]:
	if _cache.is_empty():
		_cache = _load_dir(GATES_DIR)
	return _cache


static func all_bosses() -> Array[SoloGateData]:
	if _boss_cache.is_empty():
		_boss_cache = _load_dir(BOSSES_DIR)
	return _boss_cache


## 関門・主のどちらのidでも引ける。
static func find_by_id(id: String) -> SoloGateData:
	if id.is_empty():
		return null
	for gate in all_gates() + all_bosses():
		if gate.id == id:
			return gate
	return null


## 今週の主に出る主。
static func contested() -> Array[SoloGateData]:
	return all_bosses().filter(
		func(boss: SoloGateData) -> bool: return boss.contest != SoloGateData.Contest.NONE
	)


static func _load_dir(path: String) -> Array[SoloGateData]:
	var found: Array[SoloGateData] = []
	var dir := DirAccess.open(path)
	if dir == null:
		return found
	var names := dir.get_files()
	names.sort()
	for name in names:
		# エクスポート後は "<name>.tres.remap" として格納される(Architecture.md 5章)。
		var base := name.trim_suffix(".remap")
		if not base.ends_with(".tres"):
			continue
		var gate: SoloGateData = load(path + "/" + base)
		if gate != null:
			found.append(gate)
	found.sort_custom(func(a: SoloGateData, b: SoloGateData) -> bool: return a.order < b.order)
	return found
