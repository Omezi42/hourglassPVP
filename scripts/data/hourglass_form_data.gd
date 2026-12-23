class_name HourglassFormData
extends Resource
## 器1種の形(Architecture.md 10.19節)。`tools/forms/{id}.py` から `tools/forms/build.py` が作る。手で書き換えない。
##
## 座標は設計図(x = -220〜220、y = 0〜560。足元が 560)。砂術は紋章だけを持つ。

## ガラスより奥・手前の部品(440x560)と、紋章(560x560 の白い影)。gzip で縮めた SVG。
@export var back := PackedByteArray()
@export var front := PackedByteArray()
@export var mark := PackedByteArray()
## 首から部屋の端までのガラスの半分の幅(等間隔)。上下の部屋は同じ形。
@export var glass_widths := PackedFloat32Array()
## 首の位置と、部屋1つの高さ。
@export var neck := Vector2(0, 300)
@export var room_height := 150.0
## 当たったときに鳴る素材(`SoundBank.VESSELS`)。部品の材質から決まる。
@export var rings_as := "glass"
## 砂の面の高さの表(16ビット整数の並び)。読み方は `HourglassSandLevels`。
@export var levels := PackedByteArray()
## 作った元(記述・道具・砂の色)のハッシュ。`tools/check_forms.py` が見る。
@export var source_hash := ""


func is_vessel() -> bool:
	return not glass_widths.is_empty()


## `layer` は `back` / `front` / `mark`。
func svg(layer: String) -> String:
	var packed: PackedByteArray = get(layer)
	return packed.decompress_dynamic(-1, FileAccess.COMPRESSION_GZIP).get_string_from_utf8()
