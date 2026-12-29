class_name SandFront
extends Resource
## 手前の砂の面1枚(Architecture.md 10.24節)。座標は基準解像度の画面の上の位置。

enum Tone {
	## 画面の砂(その日の砂の色のまま)。
	DAY,
	## 対局の自分の側。明るく暖かい。
	WARM,
	## 対局の相手の側。暗く冷えている。
	COLD,
}

@export var tone: Tone = Tone.DAY
## 砂の面が始まる高さと、描く範囲の下端(ほかの面に隠れる所は描かない)。
@export var top := 552.0
@export var bottom := 720.0
## 盛り上がり(x=位置 / y=高さ / z=幅)。
@export var drifts: Array[Vector3] = []
## 斜面(xy=低い側 / zw=高い側)。z が x 以下なら使わない。
@export var slope := Vector4.ZERO
## 尾根。左から順の点をなめらかに結ぶ。
@export var crest: Array[Vector2] = []


## 尾根の `x` の所の高さ(稜線に物を立てるため)。
func crest_at(x: float) -> float:
	for i in crest.size() - 1:
		if x <= crest[i + 1].x:
			var along := (x - crest[i].x) / (crest[i + 1].x - crest[i].x)
			return lerpf(crest[i].y, crest[i + 1].y, smoothstep(0.0, 1.0, along))
	return top if crest.is_empty() else crest.back().y


## 盛り上がりも足した、`x` の所の砂の上端(細かなうねりは含めない)。
func top_at(x: float) -> float:
	var y := crest_at(x)
	for drift in drifts:
		y -= drift.y * pow(maxf(1.0 - absf(x - drift.x) / drift.z, 0.0), 2.0)
	return y


func colors(palette: SandPalette) -> PackedColorArray:
	match tone:
		Tone.WARM:
			return palette.warm
		Tone.COLD:
			return palette.cold
	return PackedColorArray([palette.sand_hi, palette.sand_mid, palette.sand_low])
