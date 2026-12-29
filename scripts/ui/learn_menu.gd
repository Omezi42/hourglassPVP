class_name LearnMenu
extends SandWindow
## ホームのルールブックから開く、覚える・読む入口の窓(GameDesign.md 9章)。1局遊んで覚えるのを先頭に置く。

signal tutorial_requested
signal rules_requested
signal screen_guide_requested
signal keyword_dict_requested

const WIDE := 560.0
const TITLE := "ルールを覚える"


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	move_to_front()
	rise()


func apply_orientation(_portrait: bool) -> void:
	if visible:
		refill()


func _fill() -> void:
	_add("1局遊んで覚える", "すなえるの言うとおりに、最初の1局を指す", tutorial_requested)
	_add("遊び方", "動く例を見ながら、ルールを順に読む", rules_requested)
	_add("画面の見かた", "対局の画面にあるものを、1つずつ確かめる", screen_guide_requested)
	_add("キーワード辞書", "札に出てくる言葉を調べる", keyword_dict_requested)


## 入口を押したら閉じてから知らせる(開いた先から戻ったとき、窓を残さない)。
func _add(heading: String, note: String, request: Signal) -> void:
	var row := SandRow.new(heading, note, room(), unit)
	row.pressed.connect(
		func() -> void:
			close()
			request.emit()
	)
	body.add_child(row)
