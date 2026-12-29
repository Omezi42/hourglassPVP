class_name ConfirmModal
extends SandWindow
## 確かめる窓。「知らせ(1つ)」と「確かめ(する・やめる)」の両方を受け持つ。

signal confirmed
signal cancelled

const WIDE := 500.0
const MESSAGE_PX := 18

var _message := ""
var _go_text := ""
var _cancel_text := ""
var _danger := false


func _init() -> void:
	super()
	wide = WIDE


## 知らせ。押して閉じるだけ。
func open_notice(heading: String, message: String, ok_text: String = "閉じる") -> void:
	_ask(heading, message, ok_text, "", false)


## 確かめ。`danger` は取り返せない操作。
func open_confirm(
	heading: String,
	message: String,
	confirm_text: String,
	cancel_text: String = "やめる",
	danger: bool = false
) -> void:
	_ask(heading, message, confirm_text, cancel_text, danger)


func _ask(
	heading: String, message: String, go_text: String, cancel_text: String, danger: bool
) -> void:
	title = heading
	_message = message
	_go_text = go_text
	_cancel_text = cancel_text
	_danger = danger
	rise()


func _fill() -> void:
	hide_close()
	say(_message, MESSAGE_PX)
	set_go(_go_text, _on_go)
	if not _cancel_text.is_empty():
		set_side(_cancel_text, dismiss)
	if _danger:
		warn_go()


## 知らせは、板の外やEscでは閉じない(読んだことにしないため)。
func can_leave() -> bool:
	return not _cancel_text.is_empty()


func dismiss() -> void:
	if not can_leave() or not is_open():
		return
	close()
	cancelled.emit()


func _on_go() -> void:
	close()
	confirmed.emit()
