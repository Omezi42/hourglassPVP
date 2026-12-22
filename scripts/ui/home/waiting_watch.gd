class_name WaitingWatch
extends Node
## ランクマッチで相手を待っている人の数を、画面が見えているあいだ一定の間隔で読む(GameDesign.md 9章・11章)。

signal counted

## 待っている人の数。負なら分からない(通信できない)。
var count := -1
var _timer := Timer.new()


func _ready() -> void:
	_timer.wait_time = RankedMatchmakingQueue.WAITING_POLL_SECONDS
	_timer.timeout.connect(look)
	add_child(_timer)
	_timer.start()


func look() -> void:
	var host := get_parent() as CanvasItem
	if host == null or not host.is_visible_in_tree():
		return
	if NetSession.client == null or not await NetSession.sign_in():
		count = -1
	else:
		count = await RankedMatchmakingQueue.count_waiting(NetSession.client, NetSession.uid())
	counted.emit()


## 0人のときは人数を出さない(「誰もいない」と伝えないため)。
func line() -> String:
	if count > 0:
		return "いま %d人が相手を待っています" % count
	return "待っている間はCPUと対戦できます" if count == 0 else ""
