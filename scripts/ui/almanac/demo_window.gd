class_name DemoWindow
extends SandWindow
## 縦の図鑑で「実演を見る」を押すと立つ窓(GameDesign.md 9章「縦の砂時計図鑑」)。実演を画面の幅で見せる。

const START_SECONDS := 0.3
const DEMO_WIDE := 560.0

var _card: CardData
var _frame: DemoFrame


func open(card: CardData) -> void:
	_card = card
	title = card.display_name
	rise()


func _fill() -> void:
	_frame = DemoFrame.new()
	_frame.fit(minf(room(), DEMO_WIDE))
	_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	body.add_child(_frame)
	_frame.show_card(_card, -1, START_SECONDS)


func close() -> void:
	if _frame != null:
		_frame.stop()
	super()
