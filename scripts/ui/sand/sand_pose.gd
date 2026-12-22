class_name SandPose
extends Resource
## 1つの画面の地形の姿(Architecture.md 10.24節)。日・地平線・遠くの砂丘・手前の砂の面。
## `resources/sand_poses/{画面}.tres` に置き、`SandScene` へ渡す。

## 日の中心と半径。半径0なら日を出さない。
@export var disc_at := Vector2.ZERO
@export var disc_radius := 0.0
## 空がいちばん明るくなる高さ。
@export var horizon := 440.0
## 地平線のあたりの空の明るさ(0 = 暗い夜空、1 = もやの色)。
@export var glow := 0.0
## 遠くの砂丘を奥から3つ(xy=頂 / z=左の傾き / w=右の傾き)。
@export var dunes: Array[Vector4] = []
## 手前の砂の面。奥から順。
@export var fronts: Array[SandFront] = []
## 模様の大きさ(縦画面は大きくする)。
@export var pattern_scale := 1.0
