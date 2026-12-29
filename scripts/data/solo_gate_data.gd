class_name SoloGateData
extends Resource
## ソロモードの関門・主1つぶん(GameDesign.md 27章「関門」「主」)。
## 関門は `data/solo_gates/{id}.tres`、主は `data/solo_bosses/{id}.tres`。1つ足すのは `.tres` を
## 1個作るだけで済む(Architecture.md 10.15節)。

## 保存データ・`.tres`が整数で持つため末尾へ足す(Pitfalls.md)。
enum WinCondition { HP_ZERO, SURVIVE_TURNS, DESTROY_ALL_ENEMY_UNITS, WIN_WITHIN_TURNS }
## 今週の主で競う数字。`NONE` は今週の主に出ない。
enum Contest { NONE, FEW_TURNS, MUCH_HP }

@export var id: String = ""
@export var display_name: String = ""
## 1〜2行の説明。板・対局中の札・負けたときの結果に出す。
@export var description: String = ""
## 並び順。関門は画面の左から、主は現れる順。
@export var order: int = 0
## 画面に立つ器(`HourglassForms` のキー)。
@export var vessel: String = ""
## 主が現れるのに要る、越えた関門の数。関門は0。
@export var opens_at: int = 0
@export var contest: Contest = Contest.NONE

## 初期盤面。`"id:体力:攻撃力"`(`PuzzleStageData` と同じ表現)。空なら空の盤面。
@export var own_board_units: Array[String] = []
@export var foe_board_units: Array[String] = []

@export var win_condition: WinCondition = WinCondition.HP_ZERO
## `SURVIVE_TURNS` はこの`MatchState.turn_count`を超えた自分の手番で勝ち、
## `WIN_WITHIN_TURNS` はこれを超えた相手の手番で負け(期限)。
@export var survive_turns: int = 0

## `MatchState.sand_drop_count` へそのまま渡す。既定1。
@export var sand_drop_count: int = 1
## `MatchState.flip_disabled` へそのまま渡す。
@export var flip_disabled: bool = false
## `MatchState.clash_damage_multiplier` へそのまま渡す。既定1。
@export var clash_damage_multiplier: int = 1

## 対局開始時に相手のHPへ足す(主の「HPが8多い」、速攻勝負・急ぎの主は負の値)。
@export var foe_hp_bonus: int = 0
## 相手が自分のデッキの写しを使う(鏡写し・鏡の主)。
@export var foe_uses_player_deck: bool = false
## 相手の作戦(`CardCpuDecks`のid)。自分のデッキの写しを使うものは空。
@export var cpu_deck: String = ""
## 相手の山札の砂時計がすべて疾走を持ち、出た瞬間に砂が2粒落ちる(急ぎの主)。
@export var foe_quick: bool = false
## 0以外なら双方の反転権をこの回数にする(反転の応酬)。
@export var flip_rights: int = 0


func is_boss() -> bool:
	return opens_at > 0
