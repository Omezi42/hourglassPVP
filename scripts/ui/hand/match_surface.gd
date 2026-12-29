class_name MatchSurface
extends Control
## 手札と12枠の上を覆う透明な受け口(Architecture.md 10.25節)。札・駒・空き枠の上だけで入力を受け、
## ほかは下の部品(手番の板・情報帯)へ通す。押した後の動きは、離すまでここへ届く。

var _gesture: CardMatchGesture


func _init(gesture: CardMatchGesture) -> void:
	_gesture = gesture
	mouse_filter = Control.MOUSE_FILTER_STOP


func _has_point(point: Vector2) -> bool:
	return _gesture.covers(point)


func _gui_input(event: InputEvent) -> void:
	if ClickArea.is_primary_click(event):
		_gesture.press()
	elif ClickArea.is_primary_release(event):
		# スマホで通知などに指を取られたときは、離したことにしない。
		if event.is_canceled():
			_gesture.abandon()
		else:
			_gesture.release()


## 別の窓へ移ると、この後の「離した」は届かない。引いたままにしない。
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_gesture.abandon()
