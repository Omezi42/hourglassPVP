class_name SandChoice
extends Control
## 並んだ語から1つを選ぶ(「標準 大」「すべて 砂時計 砂術」)。選んでいる語の下に、砂色の太い線を引く。
## 幅に収まらない語は次の行へ送る。

signal picked(index: int)

const GAP := 24.0
## 1行の高さ。指で押せる高さにする(GameDesign.md 9章)。
const ROW := 40.0
const PORTRAIT_ROW := 72.0
const REACH := 11.0

var chosen := -1:
	set(value):
		chosen = value
		for i in _words.size():
			_words[i].chosen = i == value
var _words: Array[SandWord] = []


## `room` の幅に、`px` の大きさの字で並べる。`unit` は長さの倍率。
func _init(labels: Array, now: int, px: int, room: float, unit := 1.0) -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tall := row()
	var at := Vector2(0.0, tall * 0.5 + px * SandWindow.BASELINE)
	var lines := 1
	for i in labels.size():
		var word := SandWord.make(str(labels[i]), SandWord.On.NIGHT, false)
		var broad := SandText.width_of(word.label, px)
		if at.x > 0.0 and at.x + broad > room:
			at = Vector2(0.0, at.y + tall)
			lines += 1
		word.place(at, px, HORIZONTAL_ALIGNMENT_LEFT, reach(px, unit))
		word.quiet = true
		word.pressed.connect(_on_pressed.bind(i))
		add_child(word)
		_words.append(word)
		at.x += broad + GAP * unit
	custom_minimum_size = Vector2(room, tall * lines)
	chosen = now


static func row() -> float:
	return PORTRAIT_ROW if ScreenOrientation.is_portrait() else ROW


## 1行の高さいっぱいを押せるようにする、字の外の幅。
static func reach(px: int, unit: float) -> Vector2:
	return Vector2(REACH * unit, (row() - px) * 0.5)


func _on_pressed(index: int) -> void:
	chosen = index
	picked.emit(index)
