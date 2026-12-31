class_name DailyMissionPanel
extends SandWindow
## 今日のミッションの確認と受け取り(GameDesign.md 23章)。

## 受け取った瞬間、押した場所と額を運ぶ。残高へ飛ばすのは、残高の場所を知っている `HomeScreen`。
signal reward_claimed(from_rect: Rect2, amount: int)
signal battle_requested

const WIDE := 640.0
const TITLE := "デイリーミッション"
const NOTE := "毎日0時に入れ替わります。%d手より短い対局は数えません。"
const GO := "対戦する"
const FAILED := "いま受け取れませんでした。接続を確かめてください"

var _note: SandNote


func _init() -> void:
	super()
	title = TITLE
	wide = WIDE


func open() -> void:
	rise()


func _fill() -> void:
	var missions := DailyMissionService.missions(_uid())
	var any := missions.any(func(row: Dictionary) -> bool: return row["done"])
	for mission in missions:
		var row := ClaimRow.new()
		row.heading = mission["text"]
		row.reward = CurrencyRules.label_text(int(mission["reward"]))
		row.now = mission["progress"]
		row.goal = mission["goal"]
		row.done = mission["claimed"]
		row.can_claim = mission["done"]
		row.has_side = any
		row.claimed.connect(_on_claimed.bind(String(mission["id"]), int(mission["reward"])))
		body.add_child(row.lay(room(), unit))
	_note = say(NOTE % CurrencyRules.MIN_MOVES, CAPTION_PX, true)
	if missions.any(func(row: Dictionary) -> bool: return row["progress"] < row["goal"]):
		set_go(GO, _on_go)


## どの課題も対局で進む。開いた先から戻ったとき、窓を残さない。
func _on_go() -> void:
	close()
	battle_requested.emit()


## 通信できないときは受け取らせない(残高はアカウントにあり、手元で増やしても次の通信で消えるため)。
func _on_claimed(from: Rect2, id: String, amount: int) -> void:
	if not DailyMissionService.claim(_uid(), id):
		_note.text = FAILED
		return
	reward_claimed.emit(from, amount)
	refill()


static func _uid() -> String:
	if NetSession.client == null or NetSession.client.auth == null:
		return ""
	return NetSession.client.auth.uid
