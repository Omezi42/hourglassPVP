class_name PuzzleStageData
extends Resource
## リーサルパズル1問ぶんの初期配置(GameDesign.md 24章)。
##
## カードと同じくデータ駆動で持ち、問題を1問足すのは `.tres` を1個作るだけで済ませる。
## **盤面の駒は「id:体力:攻撃力」の文字列**として持つ。Inspector から1行で読めて、
## 総量から導けない値(あらかじめ砂が落ちている状態)をそのまま書けるため。

## 一覧と保存に使う一意の識別子。
@export var id: String = ""
## 一覧に出す題。
@export var title: String = ""
## 問題の狙いを1行で。何を覚えるための問題かを示す。
@export var hint: String = ""
## 一覧の並び。小さいほど前(易しい順)。
@export var order: int = 0
## 相手のHP。これを0にできればクリア。
@export var foe_hp: int = 10
## 自分のHP。表示のためだけに持つ。
@export var own_hp: int = MatchState.INITIAL_HP
## そのターンに使えるマナ。
@export var mana: int = 0
## 手札のカードid。並べた順に手札へ入る。
@export var hand_ids: Array[String] = []
## 自陣の駒。`"sand:4:1"` = サンドが体力4・攻撃力1。空きは飛ばして詰めて置く。
@export var own_units: Array[String] = []
## 敵陣の駒。書き方は自陣と同じ。
@export var foe_units: Array[String] = []


## 題から「第N問 」を除いた名前(番号は、砂時計の並びの側が持つ)。
func short_title() -> String:
	return title.get_slice(" ", 1) if title.begins_with("第") and title.contains(" ") else title


## `"id:体力:攻撃力"` を分解する。読めない行は空の Dictionary を返す。
static func parse_unit(text: String) -> Dictionary:
	var parts := text.split(":")
	if parts.size() < 3:
		return {}
	var card := CardLibrary.find_by_id(parts[0])
	if card == null:
		return {}
	return {"card": card, "health": int(parts[1]), "attack": int(parts[2])}


## 問題集のJSON(`tools/shorts/puzzles.json` / `data/endless_puzzles.json` の `stage`)から作る。
## JSONを通ると整数が小数になるため、型をここで戻す。
static func from_dict(data: Dictionary, stage_id: String) -> PuzzleStageData:
	var stage := PuzzleStageData.new()
	stage.id = stage_id
	stage.title = data["title"]
	stage.hint = data["hint"]
	stage.foe_hp = int(data["foe_hp"])
	stage.own_hp = int(data["own_hp"])
	stage.mana = int(data["mana"])
	stage.hand_ids.assign(data["hand_ids"])
	stage.own_units.assign(data["own_units"])
	stage.foe_units.assign(data["foe_units"])
	return stage
