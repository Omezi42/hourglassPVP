class_name NumberPad
extends Control
## 数字だけを受け付ける欄へ添える、画面の上の数字(GameDesign.md 9章)。砂に浅く押した跡で、押すと深く沈む。
##
## 押した数字は `CodeTiles` へ足し、キーボードで打ったときと同じ経路を通す。
## キーはフォーカスを取らない(欄のカーソルを奪わないため)。

const DIGITS := ["1", "2", "3", "4", "5", "6", "7", "8", "9"]
const ZERO := "0"
const DELETE := "消す"
const GAP := 8.0

var _target: CodeTiles
var _keys: Array[SandKey] = []


## 砂に押した跡の1つ。
class SandKey:
	extends SandTap

	const CORNER := 0.14
	const LIP := 2.0
	const LIP_ALPHA := 0.5
	const FONT := 0.5
	const WORD_FONT := 0.34
	const DEEP := 0.22
	const DEEPER := 0.14
	const LIGHT := 0.1
	const SHADE_AT := 0.22
	const SINK := 2.0

	var _label := ""

	func _init(label: String) -> void:
		super()
		_label = label

	func _draw() -> void:
		var palette := SandPalette.today()
		var ci := get_canvas_item()
		var corner := size.y * CORNER
		var lip := Rect2(Vector2(0.0, LIP), size)
		UiKit.fill(ci, UiKit.rr(lip, corner), Color(palette.text, LIP_ALPHA))
		var light := LIGHT * _hover * (1.0 - _press)
		var deep := DEEP + DEEPER * _press
		var low := palette.sand_low.lightened(light)
		var stops := [
			[0.0, low.darkened(deep)],
			[SHADE_AT, low.darkened(DEEPER * _press)],
			[1.0, palette.sand_mid.lightened(light).darkened(DEEPER * _press)]
		]
		UiKit.vgrad(ci, UiKit.rr(Rect2(Vector2.ZERO, size), corner), stops)
		var px := roundi(size.y * (FONT if _label.length() == 1 else WORD_FONT))
		var foot := size * 0.5 + Vector2(0.0, px * SandWindow.BASELINE + SINK * _press)
		SandText.line(self, _label, foot, px, palette.ink, HORIZONTAL_ALIGNMENT_CENTER)


## `columns` が3なら電話の並び(最後の段は 消す・0)、5なら2段で「消す」を右の外に置く。
static func make(target: CodeTiles, key: Vector2, columns: int) -> NumberPad:
	var pad := NumberPad.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad._target = target
	var labels: Array = DIGITS.duplicate()
	labels.append_array([DELETE, ZERO] if columns < DIGITS.size() / 2 else [ZERO, DELETE])
	var step := key + Vector2.ONE * GAP
	for i in labels.size():
		var at := Vector2(i % columns, i / columns)
		if at.y * columns > DIGITS.size():
			# 5列では「消す」が3段目に落ちるため、2段目の右の外へ出す。
			at = Vector2(columns, at.y - 1.0)
		pad._add_key(labels[i], Rect2(at * step, key))
	return pad


func set_disabled(disabled: bool) -> void:
	for key in _keys:
		key.disabled = disabled


func _add_key(label: String, area: Rect2) -> void:
	var key := SandKey.new(label)
	key.position = area.position
	key.size = area.size
	key.pressed.connect(_delete if label == DELETE else _type.bind(label))
	_keys.append(key)
	add_child(key)
	custom_minimum_size = custom_minimum_size.max(area.end)


func _type(digit: String) -> void:
	if _target.input.editable and _target.code.length() < _target.digits:
		_target.type(_target.code + digit)


func _delete() -> void:
	if _target.input.editable and not _target.code.is_empty():
		_target.type(_target.code.left(-1))
