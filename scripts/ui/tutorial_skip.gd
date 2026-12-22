class_name TutorialSkip
extends Control
## 誘導対局の間、画面の左下の端に固定して出す「スキップ」(GameDesign.md 18章)。押すと確かめたうえで、
## `CardMatchScreen.abandon_match()` → `back_pressed` という、待っている間のCPU戦を
## 打ち切る経路(11章)と同じ形でホームへ抜ける。勝敗・砂金・戦績・リプレイのいずれも
## 残らず、`UiState.mark_tutorial_done()` も呼ばない(スキップは「終えた」扱いにしないため)。

const BUTTON_SIZE := Vector2(112, 32)
const FONT_SIZE := 14
const BUTTON_POSITION := Vector2(44, 620)
## 縦は指で押せる高さを取る。
const PORTRAIT_BUTTON_SIZE := Vector2(148, 72)
const PORTRAIT_FONT_SIZE := 24
const PORTRAIT_MARGIN := Vector2(16, 24)
const CONFIRM_SCENE := "res://scenes/confirm_modal.tscn"
const TITLE := "誘導対局を飛ばしますか?"
const BODY := "メニューの「遊び方」からいつでも遊べます"

var _screen: Control
## 今の手順の番号を返す(通過数へ飛ばした手順を残すため)。
var _step_index: Callable
var _confirm: ConfirmModal
var _button: Button


func _init(screen: Control, step_index: Callable) -> void:
	_screen = screen
	_step_index = step_index
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_button = CodedButton.make("スキップ", BUTTON_SIZE)
	_button.pressed.connect(_on_skip_pressed)
	add_child(_button)

	_confirm = load(CONFIRM_SCENE).instantiate()
	_confirm.confirmed.connect(_on_skip_confirmed)
	_screen.add_child(_confirm)


func apply_layout(layout: CardMatchLayout) -> void:
	size = layout.screen_size
	var button_size := PORTRAIT_BUTTON_SIZE if layout.portrait else BUTTON_SIZE
	var font_size := PORTRAIT_FONT_SIZE if layout.portrait else FONT_SIZE
	_button.add_theme_font_size_override("font_size", font_size)
	_button.custom_minimum_size = button_size
	_button.size = button_size
	_button.position = BUTTON_POSITION
	if layout.portrait:
		_button.position = Vector2(
			PORTRAIT_MARGIN.x, layout.screen_size.y - PORTRAIT_MARGIN.y - button_size.y
		)


func _on_skip_pressed() -> void:
	_confirm.open_confirm(TITLE, BODY, "飛ばす", "もどる")


func _on_skip_confirmed() -> void:
	FunnelService.reach_tutorial_skip(_step_index.call())
	_screen.abandon_match()
	_screen.back_pressed.emit()
