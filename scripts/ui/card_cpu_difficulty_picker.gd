class_name CardCpuDifficultyPicker
extends SandWindow
## CPUの強さを選ぶ窓(GameDesign.md 13章「CPU戦の思考レベル」)。デッキを選んだ直後にだけ挟む。
## 選んだ値は `CardCpuDifficultySave` が覚え、次に開いたときの印になる。

signal picked(settings: CpuMatchSettings)

const WIDE := 700.0
const TITLE := "CPUの強さを選ぶ"
const NOW := "前回の強さ"
const DETAIL := "対局の設定を変える"
const ROWS := [
	{
		"value": CardCpuStrategy.Difficulty.BEGINNER,
		"name": "初級",
		"summary": "出せるカードを出し、攻撃する相手は気まぐれに決める",
	},
	{
		"value": CardCpuStrategy.Difficulty.NORMAL,
		"name": "中級",
		"summary": "得な相打ちを選び、攻撃を終えた砂時計を反転する",
	},
	{
		"value": CardCpuStrategy.Difficulty.EXPERT,
		"name": "上級",
		"summary": "返り討ちとマナの余りまで考えて指す",
	},
]

var _settings_panel := CardCpuSettingsPanel.new()


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func _ready() -> void:
	super()
	_settings_panel.closed.connect(refill)
	add_child(_settings_panel)


func open() -> void:
	rise()


func _fill() -> void:
	var now := CardCpuDifficultySave.get_difficulty()
	for row: Dictionary in ROWS:
		var value: CardCpuStrategy.Difficulty = row["value"]
		var mark := NOW if value == now else ""
		var made := SandRow.new(row["name"], row["summary"], room(), unit, mark)
		made.pressed.connect(_on_pressed.bind(value))
		body.add_child(made)
	say(CardCpuSettingsPanel.summary_of(CpuMatchSettings.load_saved()), CAPTION_PX, true)
	set_side(DETAIL, _settings_panel.open)


func _on_pressed(value: CardCpuStrategy.Difficulty) -> void:
	CardCpuDifficultySave.set_difficulty(value)
	close()
	picked.emit(CpuMatchSettings.load_saved())
