class_name SandAudit
extends RefCounted
## 砂の画面(`SandText`・`SandTap` で組んだ画面)の合格基準のうち、機械で測れるものを見る。
## 見た目の良し悪しは人が判定する。
##   1. 押せるものは指カーソル・押下音とホバー音を持ち、押せる高さが MIN_TAP 以上(GameDesign.md 9章)
##   2. 文字の実寸が MIN_FONT 以上で、画面の中に収まり、ほかの文字と重ならない

const MIN_TAP := Vector2(40.0, 72.0)
const MIN_FONT := Vector2(13.0, 20.0)
## 文字の矩形どうしの重なりをこれ以下なら見逃す(字形の余白ぶん)。
const OVERLAP_TOLERANCE := 2.0
const NAME_LENGTH := 16

var problems: Array[String] = []
## 測り終えた回数(途中のエラーで抜けたのを合格と読まないため、呼び出し側が数と照らす)。
var checked := 0
var _portrait := false
var _screen_rect := Rect2()
## 測る画面。別の絵(共有する画像など)へ描いた字は測らない。
var _view: Viewport
## いま描かれた字(キーは item・字・場所。描き直しで二重に数えない)。
var _texts: Dictionary = {}


func _init() -> void:
	SandText.listener = _hear


func finish() -> void:
	SandText.listener = Callable()


## `root` 以下を1度描き直させて測る。`tag` は問題の行の頭に付ける名前。
func check(tag: String, root: Control, portrait: bool) -> void:
	_portrait = portrait
	_screen_rect = Rect2(Vector2.ZERO, Vector2(ScreenOrientation.base_size()))
	_view = root.get_viewport()
	_texts.clear()
	_redraw(root)
	for i in 2:
		await root.get_tree().process_frame
	var seen: Array[Dictionary] = []
	for text: Dictionary in _texts.values():
		if _is_seen(text):
			seen.append(text)
			_check_text(tag, text)
	if seen.is_empty():
		problems.append("%s: 文字が1つも描かれていない" % tag)
	_check_overlaps(tag, seen)
	_check_taps(tag, root)
	checked += 1


## 板・器の上の字が、手前の砂の尾根より下(砂の後ろ)に入っていないか。測った直後に呼ぶ。
func check_buried(tag: String, pose: String) -> void:
	var sand := SandLand.front_of(pose, SandLand.front_count(pose) - 1)
	for text: Dictionary in texts():
		if not _is_behind_sand(text["item"]):
			continue
		var rect: Rect2 = text["rect"]
		for x: float in [rect.position.x, rect.get_center().x, rect.end.x]:
			if rect.end.y > sand.crest_at(x):
				problems.append("%s: 文字「%s」が砂に隠れる" % [tag, text["name"]])
				break


## 開いてある画面の向きを変えても、`part` が手前の砂のすぐ奥(`ahead` なら手前)の層に残るか。見たら元の向きへ戻す。
## 砂の面の数は、縦横で違うことがある。
func check_turned(tag: String, screen: SandScreen, part: Node, ahead := false) -> void:
	var portrait := ScreenOrientation.is_portrait()
	await _turn(screen, not portrait)
	var view := screen._view
	var layer := part
	while layer.get_parent() != view:
		layer = layer.get_parent()
	var nearest: int = view._panes.back().get_index()
	var at := layer.get_index()
	if (at <= nearest) if ahead else (at != nearest - 1):
		var side := "手前" if ahead else "すぐ奥"
		problems.append("%s: 向きを変えると、手前の砂の%sから外れる" % [tag, side])
	await _turn(screen, portrait)


static func _turn(screen: SandScreen, portrait: bool) -> void:
	ScreenOrientation.force_portrait_for_test(portrait)
	screen.settle()
	screen.apply_orientation(portrait)
	await screen.get_tree().process_frame


## 手前の砂より奥の層(`SandView`)に置いた字か。
static func _is_behind_sand(item: Node) -> bool:
	while item != null:
		if item is SandView:
			return true
		item = item.get_parent()
	return false


## 測ったばかりの文字(`{"name", "rect", "px", "item"}`)。画面ごとの追加の検査に使う。
func texts() -> Array:
	return _texts.values().filter(_is_seen)


func _hear(item: CanvasItem, text: String, rect: Rect2, px: int) -> void:
	var xf := item.get_global_transform()
	var zoom := xf.get_scale().y
	var entry := {
		"name": text.left(NAME_LENGTH),
		"rect": Rect2(xf * rect.position, rect.size * zoom),
		"px": px * zoom,
		"item": item,
	}
	_texts["%d/%s/%s" % [item.get_instance_id(), text, rect]] = entry


func _redraw(node: Node) -> void:
	if node is CanvasItem:
		(node as CanvasItem).queue_redraw()
	for child in node.get_children():
		_redraw(child)


## 巻物の外へ出ている行は見えないので測らない。
func _is_seen(text: Dictionary) -> bool:
	# 描いた後の1コマで片づいた物。
	if not is_instance_valid(text["item"]):
		return false
	var node: Node = text["item"]
	if node.get_viewport() != _view:
		return false
	while node != null:
		if node is ScrollContainer:
			return (node as Control).get_global_rect().grow(1.0).encloses(text["rect"])
		node = node.get_parent()
	return true


func _check_text(tag: String, text: Dictionary) -> void:
	var need := MIN_FONT.y if _portrait else MIN_FONT.x
	if text["px"] + 0.5 < need:
		problems.append("%s: 文字「%s」が %.0fpx < %.0fpx" % [tag, text["name"], text["px"], need])
	if not _screen_rect.grow(1.0).encloses(text["rect"]):
		problems.append("%s: 文字「%s」が画面からはみ出す %s" % [tag, text["name"], text["rect"]])


func _check_overlaps(tag: String, seen: Array[Dictionary]) -> void:
	for i in seen.size():
		var one: Rect2 = (seen[i]["rect"] as Rect2).grow(-OVERLAP_TOLERANCE)
		for j in range(i + 1, seen.size()):
			var other: Rect2 = (seen[j]["rect"] as Rect2).grow(-OVERLAP_TOLERANCE)
			if one.intersects(other):
				var names := [tag, seen[i]["name"], one, seen[j]["name"], other]
				problems.append("%s: 文字「%s」%s と「%s」%s が重なる" % names)


func _check_taps(tag: String, node: Node) -> void:
	# 実演の枠の中で動いている対局画面は、絵として見せるだけで押させない。
	if node is SubViewport:
		return
	if node is CanvasItem and not (node as CanvasItem).is_visible_in_tree():
		return
	if node is SandTap and not (node as SandTap).disabled:
		_check_tap("%s: %s" % [tag, _name_of(node)], node)
	for child in node.get_children():
		_check_taps(tag, child)


func _check_tap(label: String, tap: SandTap) -> void:
	if tap.mouse_default_cursor_shape != Control.CURSOR_POINTING_HAND:
		problems.append("%s が指カーソルにならない" % label)
	if not _has_sound(tap.pressed) or not _has_sound(tap.mouse_entered):
		problems.append("%s に押下音・ホバー音がつながっていない" % label)
	var tall := (tap.size.y + tap.reach.y * 2.0) * tap.get_global_transform().get_scale().y
	var need := MIN_TAP.y if _portrait else MIN_TAP.x
	if tall + 0.5 < need:
		problems.append("%s の押せる高さ %.0fpx < %.0fpx" % [label, tall, need])


static func _name_of(node: Node) -> String:
	return "「%s」" % (node as SandWord).label if node is SandWord else str(node.name)


static func _has_sound(from: Signal) -> bool:
	for link in from.get_connections():
		if (link["callable"] as Callable).get_method() in [&"play", &"_on_button_hovered"]:
			return true
	return false
