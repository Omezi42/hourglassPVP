class_name CardMatchSelection
extends RefCounted
## 対局画面でいま何を選んでいるか。手札の1枚か、自分の場の1枠のどちらかしか選べない。
## 選択の状態を1箇所へまとめ、CardMatchScreen 側の分岐を減らすために切り出している。

enum Kind {
	NONE,
	## 手札の1枚を選んでいる。
	HAND,
	## 自分の場の1枠を選んでいる。
	BOARD,
	## 設置効果の対象を選んでいる途中。出す枠までは決まっている。
	TARGETING,
	## 反転権の対象を選んでいる途中(GameDesign.md 2章)。敵味方どちらの枠でも選べる。
	FLIP_RIGHT,
	## 2段の対象選択の2段目(GameDesign.md 9章)。相手の駒は選び済みで、移す先・戦わせる先の自分の駒を選んでいる。
	TARGETING_ALLY,
}

## 攻撃の予測で「いま指している相手」を表す(GameDesign.md 9章)。
## `NO_HOVER` なら誰も指していない、`FACE` なら相手のHP帯、0以上なら相手の枠。
const NO_HOVER := -2
const FACE := -1

var kind: int = Kind.NONE
var hand_index := -1
var slot := -1
var hover_target := NO_HOVER
## 2段目で控える、1段目に選んだ相手の駒。
var foe_side := -1
var foe_slot := -1


func clear() -> void:
	kind = Kind.NONE
	hand_index = -1
	slot = -1
	foe_side = -1
	foe_slot = -1


func select_hand(index: int) -> void:
	kind = Kind.HAND
	hand_index = index
	slot = -1


func select_board(p_slot: int) -> void:
	kind = Kind.BOARD
	slot = p_slot
	hand_index = -1


## 設置効果の対象選択へ入る。出すカードと置く枠は決まっている。
func await_target(index: int, p_slot: int) -> void:
	kind = Kind.TARGETING
	hand_index = index
	slot = p_slot


## 2段目(自分の駒を選ぶ)へ進む。出すカードと置く枠は1段目のまま、選んだ相手の枠を控える。
func await_ally(p_foe_side: int, p_foe_slot: int) -> void:
	kind = Kind.TARGETING_ALLY
	foe_side = p_foe_side
	foe_slot = p_foe_slot


## 2段目から1段目(相手を選ぶ)へ戻る。
func back_to_foe() -> void:
	kind = Kind.TARGETING
	foe_side = -1
	foe_slot = -1


## 反転権の対象選択へ入る。手札もどの枠を出すかも持たない、単独の行動。
func begin_flip_right() -> void:
	kind = Kind.FLIP_RIGHT
	hand_index = -1
	slot = -1


## 何も選んでいない。取り消しの操作を受けるかどうかの判定に使う。
func is_empty() -> bool:
	return kind == Kind.NONE


## 1段目・2段目のどちらでも対象を選んでいる途中なら true。
func is_targeting() -> bool:
	return kind == Kind.TARGETING or kind == Kind.TARGETING_ALLY


func is_ally_stage() -> bool:
	return kind == Kind.TARGETING_ALLY


func is_flip_right() -> bool:
	return kind == Kind.FLIP_RIGHT


func is_hand_selection() -> bool:
	return kind == Kind.HAND


func is_board_selection() -> bool:
	return kind == Kind.BOARD


func hover(target: int) -> void:
	hover_target = target


func unhover() -> void:
	hover_target = NO_HOVER


func is_hand(index: int) -> bool:
	return kind == Kind.HAND and hand_index == index
