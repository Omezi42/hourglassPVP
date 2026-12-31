class_name WelcomeOffer
extends RefCounted
## はじめの7日の窓を、画面へ重ねて出す(GameDesign.md 23章)。ホームと関門の画面が1つずつ持つ。

signal closed
## 受け取った瞬間、押した場所と額を運ぶ。
signal reward_claimed(from_rect: Rect2, amount: int)

var _host: Control
var _panel: WelcomeDaysPanel
var _checking := false


func _init(host: Control) -> void:
	_host = host


## 今日のぶんがまだなら窓を出す。**通信できないときは出さない**(受け取れないため)。
## サインインを待つ間に二重に開かない。
func offer() -> void:
	if _checking or NetSession.auth == null:
		return
	if _panel != null and _panel.visible:
		return
	_checking = true
	var signed_in: bool = await NetSession.sign_in()
	_checking = false
	if not signed_in or not _host.visible or not WelcomeDays.can_claim_today():
		return
	if _panel == null:
		_panel = WelcomeDaysPanel.new()
		_panel.closed.connect(closed.emit)
		_panel.reward_claimed.connect(reward_claimed.emit)
		_host.add_child(_panel)
	else:
		_host.move_child(_panel, _host.get_child_count() - 1)
	_panel.open()
