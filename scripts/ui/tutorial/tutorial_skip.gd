class_name TutorialSkip
extends Control
## 誘導対局の間、画面の左下に出す「スキップ」(GameDesign.md 18章)。押すと確かめたうえで、
## `CardMatchScreen.abandon_match()` → `back_pressed` という、待っている間のCPU戦を
## 打ち切る経路(11章)と同じ形でホームへ抜ける。勝敗・砂金・戦績・リプレイのいずれも
## 残らず、`UiState.mark_tutorial_done()` も呼ばない(スキップは「終えた」扱いにしないため)。

const LABEL := "スキップ"
const TITLE := "誘導対局を飛ばしますか?"
const BODY := "メニューの「遊び方」からいつでも遊べます"
## 字の足元の線の左端・大きさ・押せる範囲の広がり。左下の隅にある版の表示の上へ置く。
const AT := Vector2(34, 676)
const FONT_SIZE := 18
const REACH := Vector2(22, 12)
const PORTRAIT_AT := Vector2(30, 1206)
const PORTRAIT_FONT_SIZE := 28
const PORTRAIT_REACH := Vector2(28, 26)

var _screen: Control
## 今の手順の番号を返す(通過数へ飛ばした手順を残すため)。
var _step_index: Callable
var _word := SandWord.make(LABEL, SandWord.On.SAND)
var _confirm := ConfirmModal.new()


func _init(screen: Control, step_index: Callable) -> void:
	_screen = screen
	_step_index = step_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_word.pressed.connect(_on_skip_pressed)
	add_child(_word)
	_confirm.confirmed.connect(_on_skip_confirmed)
	_screen.add_child(_confirm)


func apply_layout(layout: CardMatchLayout) -> void:
	if layout.portrait:
		_word.place(PORTRAIT_AT, PORTRAIT_FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT, PORTRAIT_REACH)
	else:
		_word.place(AT, FONT_SIZE, HORIZONTAL_ALIGNMENT_LEFT, REACH)


func _on_skip_pressed() -> void:
	# すなえると印より手前へ出す。
	_confirm.move_to_front()
	_confirm.open_confirm(TITLE, BODY, "飛ばす", "もどる")


func _on_skip_confirmed() -> void:
	FunnelService.reach_tutorial_skip(_step_index.call())
	_screen.abandon_match()
	_screen.back_pressed.emit()
