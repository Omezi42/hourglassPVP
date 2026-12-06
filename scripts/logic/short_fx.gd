class_name ShortFx
extends RefCounted
## 設定の「演出を短く」(GameDesign.md 9章)。メニューで切り替え、`user://` へ残す
## (Autoloadを使わずstaticで持つ流儀。TextSize と同じ)。
##
## 短くするのはカードごとの固有演出と、決着のHPの器の砕けだけ。ほかの演出・操作への反応は変えない。
## 部品は再生を始めるときに `factor()` を読む。

const SAVE_PATH := "user://short_fx.json"
const KEY_ON := "on"
## 「短く」のとき、尺へ掛ける倍率。
const SHORT_FACTOR := 0.5

static var _loaded := false
static var _on := false


static func is_on() -> bool:
	_ensure_loaded()
	return _on


static func set_on(value: bool) -> void:
	_ensure_loaded()
	if _on == value:
		return
	_on = value
	_save()


## 撮影・テスト用。`user://` へ書かずにこの起動の間だけ切り替える。
static func set_for_test(value: bool) -> void:
	_loaded = true
	_on = value


static func factor() -> float:
	return SHORT_FACTOR if is_on() else 1.0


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
		_on = bool(parsed.get(KEY_ON, false))


static func _save() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		return
	file.store_string(JSON.stringify({KEY_ON: _on}))
	file.close()
