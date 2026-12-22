class_name SandStage
extends RefCounted
## 対局の演出が使う道具の組(Architecture.md 10.24節)。砂粒・砂に残る跡・両者の砂の面。
## 場の駒(`CardView.stage`)と演出の進行役が同じ組を持ち、座標はすべて画面の上の位置でやり取りする。

var grains: SandGrains
var traces: SandTraces
var foe: SandGround
var own: SandGround
## 砕けた砂が流れていく先。`func(foe_side: bool) -> Vector2` の形で、墓地の字の位置を返す。
var grave := Callable()


## その砂の面の持ち主の、墓地の字の位置。
func grave_of(ground: SandGround) -> Vector2:
	return grave.call(ground == foe)


## 画面の高さから、下にある砂の面を引く。
func ground_at(y: float) -> SandGround:
	return foe if y < CardMatchLayout.current().rail_rect.get_center().y else own
