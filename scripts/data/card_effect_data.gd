class_name CardEffectData
extends Resource
## カード効果1件分のデータ(GameDesign.md 6章)。
## 「トリガー × ターゲット × エフェクト」の組み合わせで表現する。

@export var trigger: CardEnums.Trigger = CardEnums.Trigger.ON_PLAY
@export var target: CardEnums.EffectTarget = CardEnums.EffectTarget.OPPONENT_PLAYER
@export var effect_type: CardEnums.EffectType = CardEnums.EffectType.DAMAGE_PLAYER
@export var value: int = 0
## SUMMON で出す砂時計・ADD_CARD_TO_HAND で手札へ加えるカードの id。他の効果では使わない。
@export var card_id: String = ""
## GRANT_KEYWORD で与えるキーワード。他の効果では使わない(-1 = なし)。
##
## **value を流用して「守護は0番」のように持たせない。**どの整数が何を指すかを
## 呼び出し側が覚えている前提のコードになり、.tres を読んでも意味が取れなくなるため。
@export var keyword: int = -1

## コンボ系カードの発動条件(GameDesign.md 6章)。NONE(既定)なら常に発動する。
@export var condition_scope: CardEnums.ConditionScope = CardEnums.ConditionScope.NONE
## condition_scope が比べる値。HEALTH_AT_MOST は体力の上限、TOTAL_AT_LEAST は総量の下限、
## それ以外は総量(体力+攻撃力)。
## -1 は「条件なし」として扱う。
@export var condition_total: int = -1
## 対象を1体取る効果で、条件を満たす中からランダムに選ぶ(反響の刻)。プレイヤーが選べない
## トリガー(相手の手番にも起きる反転など)のための指定で、札には「ランダムな」と書く(GameDesign.md 6章)。
@export var random_target: bool = false
## 対象を1体取る効果で、条件を満たす中から体力がいちばん少ない駒を選ぶ(同点なら左の枠。追砂の刻)。
## プレイヤーは選ばず、札には「体力がいちばん少ない」と書く(GameDesign.md 6章)。
@export var lowest_health_target: bool = false
## GRANT_EFFECT で対象へ与える効果(導火線)。他の効果では使わない。
@export var granted_effect: CardEffectData
## 与えた効果を札の全文の末尾へ足して見せる段落(導火線。GameDesign.md 6章「効果を与える効果」)。書き方は `CardData.full_text` と同じ。
## granted_effect の側へ書く。
@export var shown_text: String = ""
## 同じく、場の一言へ足す短い文。
@export var shown_board: String = ""
## 対象を1体取る効果で、攻撃力がいちばん高い駒を選ぶ(同点なら左の枠。ポンプ。汲砂の刻)。
## プレイヤーは選ばず、札には「攻撃力がいちばん多い」と書く(GameDesign.md 6章)。
@export var highest_attack_target: bool = false
## TRANSFER_TOTAL_FROM_FOE で自分の砂時計へ足す総量(サイフォン)。-1 なら実際に減らした数と同じだけ足す(ドレイン)。
@export var transfer_gain: int = -1


## 場の1体を、札の決まりではなく使う人が選ぶ効果か(GameDesign.md 6章「だれが1体を選ぶか」)。
func picks_target() -> bool:
	if random_target or lowest_health_target or highest_attack_target:
		return false
	return (
		target
		in [
			CardEnums.EffectTarget.ENEMY_UNIT,
			CardEnums.EffectTarget.ALLY_UNIT,
			CardEnums.EffectTarget.ENEMY_UNIT_OR_PLAYER,
		]
	)
